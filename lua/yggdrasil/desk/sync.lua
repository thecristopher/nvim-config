-- The desk's sync: in a tab when you ask for it, and hidden on the first nvim of the day, which reads
-- everything on its own and only calls you when it needs your yes to write in the desk's database.
local actions = require("yggdrasil.desk.actions")

local M = {}

local ID = "desk-sync"
-- the session says goodbye after it writes its result, this lets you read it
local GOODBYE_MS = 3000
-- the first frames of the day belong to the opening and the logins
local START_DELAY_MS = 8000
local DAY_FILE = vim.fn.stdpath("state") .. "/yggdrasil_desk_day.json"

-- the session of the sync under way, and whether it waits for an approval
local session, waiting = nil, false
local starting = false

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Desk", id = "yggdrasil_desk_note" })
end

local function tab()
  return require("yggdrasil.claude_panel.tab")
end

local function set_waiting(value)
  if waiting ~= value then
    waiting = value
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
  end
end

local function today()
  return tostring(os.date("%Y-%m-%d"))
end

local function result_of(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  local decoded, work = pcall(vim.json.decode, ok and table.concat(lines, "\n") or "")
  return decoded and type(work) == "table" and work or nil
end

-- the result file closes the sync's tab, unless something failed and is worth reading there
local function watch_result(path)
  local watch = assert(vim.uv.new_fs_event())
  local function stop()
    if not watch:is_closing() then
      watch:close()
    end
    session = nil
    set_waiting(false)
  end
  local before = vim.uv.fs_stat(path)
  local since = before and before.mtime or { sec = 0, nsec = 0 }
  local function landed()
    local stat = vim.uv.fs_stat(path)
    local work = stat and not vim.deep_equal(stat.mtime, since) and result_of(path)
    if watch:is_closing() or not work then
      return
    end
    stop()
    -- a refused write counts too, asking again on every nvim would only nag
    require("yggdrasil.utils").write_state(DAY_FILE, { vim.json.encode({ day = today() }) })
    local message, failed = actions.sync_result(work)
    notify(message, failed and vim.log.levels.WARN or nil)
    require("yggdrasil.queue").refresh(true)
    if not failed then
      vim.defer_fn(function()
        tab().finish(ID)
      end, GOODBYE_MS)
    end
  end
  watch:start(vim.fs.dirname(path), {}, function(_, name)
    if name == vim.fs.basename(path) then
      vim.defer_fn(landed, 200)
    end
  end)
  return stop
end

---Starts a sync, or goes to the one under way.
---@param opts? { quiet?: boolean } quiet keeps it off the screen until it needs you
function M.run(opts)
  local quiet = opts ~= nil and opts.quiet == true
  local desk = require("yggdrasil.desk")
  local cfg, reason = desk.config()
  if not cfg then
    return notify(reason, vim.log.levels.WARN)
  end
  local script = vim.fn.expand(actions.SCRIPTS_DIR .. "/work.sh")
  if vim.fn.executable(script) == 0 then
    return notify("The desk-sync skill is not installed at " .. script, vim.log.levels.WARN)
  end
  if tab().alive(ID) then
    return not quiet and tab().focus(ID)
  end
  local dir = assert(desk.state_dir())
  vim.fn.mkdir(dir, "p")
  local stop = watch_result(dir .. "/work.json")
  session = actions.uuid(assert(vim.uv.random(16)))
  local opened = tab().open({
    id = ID,
    title = "Desk · Sync",
    launcher = { script, "--attended", "--session-id", session },
    dir = vim.fn.getcwd(),
    quiet = quiet,
    on_done = stop,
  })
  if not opened then
    stop()
  end
end

---Whether the sync stands still until you approve a write.
---@return boolean
function M.waiting()
  return waiting
end

-- another nvim may be syncing already, its lock holds the process id
local function elsewhere(dir)
  local ok, lines = pcall(vim.fn.readfile, dir .. "/attended.lock", "", 1)
  local pid = tonumber(ok and lines[1] or nil)
  return pid ~= nil and vim.uv.kill(pid, 0) == 0
end

local function daily()
  local script = vim.fn.expand(actions.SCRIPTS_DIR .. "/work.sh")
  local dir = require("yggdrasil.desk").state_dir()
  local last = require("yggdrasil.utils").read_json_state(DAY_FILE) or {}
  if
    vim.g.yggdrasil_desk_daily == false
    or starting
    or last.day == today()
    or not dir
    or vim.fn.executable(script) == 0
    or not tab().available()
    or tab().alive(ID)
  then
    return
  end
  starting = true
  vim.defer_fn(function()
    starting = false
    if not elsewhere(dir) then
      M.run({ quiet = true })
    end
  end, START_DELAY_MS)
end

---Syncs once a day on its own and says when the sync needs you.
function M.watch()
  local group = vim.api.nvim_create_augroup("yggdrasil_desk_sync", { clear = true })
  -- an nvim left open overnight starts the day when you come back to it
  vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained" }, {
    group = group,
    callback = function()
      if #vim.api.nvim_list_uis() > 0 then
        vim.schedule(daily)
      end
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilClaude",
    callback = function(args)
      local event = args.data and args.data.event
      if not event or not session or event.session ~= session then
        return
      end
      local asks = event.hook == "PermissionRequest"
      if asks and not waiting and not tab().visible(ID) then
        notify("The desk is ready to save and needs your yes, :Desk sync opens it")
      end
      set_waiting(asks)
    end,
  })
end

return M
