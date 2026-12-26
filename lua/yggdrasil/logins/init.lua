-- The logins the day needs (SSO, package registries, anything with a command), run one after
-- another in the background when nvim opens, so the morning starts already logged in.
-- The list lives in vim.g.yggdrasil_login_list, set in options_local.lua since it names private
-- accounts.
local actions = require("yggdrasil.logins.actions")

local M = {}

local STATE_FILE = vim.fn.stdpath("state") .. "/yggdrasil_logins.json"
local START_DELAY_MS = 2000

local running = false
-- what a failed login said may name accounts, so it is never written to disk
---@type table<string, string>
local reasons = {}

local function enabled()
  return vim.g.yggdrasil_logins ~= false and #vim.api.nvim_list_uis() > 0
end

local function configured()
  local logins, problems = actions.normalize(vim.g.yggdrasil_login_list)
  for _, problem in ipairs(problems) do
    vim.notify(problem, vim.log.levels.WARN, { title = "Logins" })
  end
  return logins
end

---@return YggLoginState
local function read_state()
  return require("yggdrasil.utils").read_json_state(STATE_FILE) or {}
end

---@param change fun(state: YggLoginState): YggLoginState|nil, any
---@param done? fun(ok: boolean, value: any)
local function change_state(change, done)
  require("yggdrasil.state").update(STATE_FILE, change, done)
end

local function alive(pid)
  local process = vim.api.nvim_get_proc(pid)
  return type(process) == "table" and process.name == "nvim"
end

local function record(name, ok, reason)
  reasons[name] = not ok and reason or nil
  change_state(function(state)
    state.last = state.last or {}
    state.last[name] = { at = os.time(), ok = ok }
    if state.pid == vim.uv.os_getpid() then
      -- several slow logins in a row outlive the lock the first one took
      state.busy_until = os.time() + actions.LOCK_S
    end
    return state
  end)
end

---@param cut? boolean
local function release(cut)
  change_state(function(state)
    return actions.released(state, vim.uv.os_getpid(), cut)
  end)
  running = false
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

local function run(cmd, on_exit)
  local ok, err = pcall(
    vim.system,
    cmd,
    { text = true, timeout = actions.TIMEOUT_MS },
    vim.schedule_wrap(function(result)
      on_exit(result.code == 0, actions.last_line(result.stderr))
    end)
  )
  if not ok then
    vim.notify(tostring(err), vim.log.levels.WARN, { title = "Logins" })
    on_exit(false)
  end
end

-- logs in unless the check says the login still holds
local function settle(login, task, done)
  local function log_in()
    task:update(("Logging in to %s"):format(login.name))
    run(login.login, function(ok, reason)
      record(login.name, ok, reason)
      done(ok)
    end)
  end
  if not login.check then
    return log_in()
  end
  run(login.check, function(holds)
    if not holds then
      return log_in()
    end
    record(login.name, true)
    done(true)
  end)
end

-- walks the logins in order, skipping the ones not due and the ones whose dependency failed
local function walk(logins, opts, task)
  local failed, index = {}, 0
  local function next_login()
    index = index + 1
    local login = logins[index]
    if not login then
      release()
      local names = vim.tbl_keys(failed)
      table.sort(names)
      return #names == 0 and task:done("Logged in")
        or task:fail(("Failed: %s"):format(table.concat(names, ", ")))
    end
    task:update(("Checking %s"):format(login.name), (index - 1) / #logins)
    local last = (read_state().last or {})[login.name]
    if actions.blocked_by(login, failed) then
      record(login.name, false)
      failed[login.name] = true
      return next_login()
    end
    if not opts.force and not actions.due(login, last, os.time()) then
      return next_login()
    end
    settle(login, task, function(ok)
      failed[login.name] = not ok or nil
      next_login()
    end)
  end
  next_login()
end

--- Runs every configured login that is due. `force` ignores every_hours and the lock another
--- nvim holds, checks still skip a login that holds.
---@param opts? { force?: boolean }
function M.ensure(opts)
  opts = opts or {}
  if not enabled() or running then
    return
  end
  local logins = configured()
  if #logins == 0 then
    return
  end
  running = true
  change_state(function(state)
    if not opts.force and actions.locked(state, os.time(), alive) then
      return nil, false
    end
    return actions.claimed(state, vim.uv.os_getpid(), os.time()), true
  end, function(ok, claimed)
    if not (ok and claimed) then
      running = false
      if not ok then
        local problem = "Could not write " .. STATE_FILE .. ", :Login tries again"
        vim.notify(problem, vim.log.levels.WARN, { title = "Logins" })
      end
      return
    end
    local task = require("yggdrasil.progress").start({
      id = "yggdrasil_logins",
      title = "Logins",
      message = "Checking what the day needs",
    })
    walk(logins, opts, task)
  end)
end

-- the nvim that was logging in closed or died, so the one you came back to takes over
local function take_over()
  if not running and actions.abandoned(read_state(), alive) then
    M.ensure()
  end
end

--- The HUD's item for the logins, nil when none is configured.
---@return table|nil
function M.hub_item()
  local logins = actions.normalize(vim.g.yggdrasil_login_list)
  if vim.g.yggdrasil_logins == false or #logins == 0 then
    return nil
  end
  local last = read_state().last
  local failed = actions.failed(logins, last)
  local desc = #failed == 0 and "Every login holds."
    or ("Failed: %s."):format(table.concat(failed, ", "))
  return {
    icon = actions.GLYPH,
    name = "Logins",
    slot = "Logins",
    count = #failed > 0 and #failed or nil,
    desc = desc,
    use = function()
      M.ensure({ force = true })
    end,
    check = function()
      return vim.list_extend({ "Logins", "" }, actions.rows(logins, last, os.time(), reasons))
    end,
  }
end

function M.setup()
  vim.api.nvim_create_user_command("Login", function()
    M.ensure({ force = true })
  end, { desc = "Run the logins the day needs" })
  vim.defer_fn(M.ensure, START_DELAY_MS)
  local group = vim.api.nvim_create_augroup("yggdrasil_logins", { clear = true })
  vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = take_over })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      if running then
        release(true)
      end
    end,
  })
end

return M
