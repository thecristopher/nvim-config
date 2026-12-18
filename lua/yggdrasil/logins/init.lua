-- The logins the day needs (SSO, package registries, anything with a command), run one after
-- another in the background when nvim opens, so the morning starts already logged in.
-- The list lives in vim.g.yggdrasil_login_list, set in options_local.lua since it names private
-- accounts.
local actions = require("yggdrasil.logins.actions")

local M = {}

local STATE_FILE = vim.fn.stdpath("state") .. "/yggdrasil_logins.json"
local START_DELAY_MS = 2000

local running = false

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

---@param state YggLoginState
local function write_state(state)
  require("yggdrasil.utils").write_state(STATE_FILE, { vim.json.encode(state) })
end

local function record(name, ok)
  local state = read_state()
  state.last = state.last or {}
  state.last[name] = { at = os.time(), ok = ok }
  write_state(state)
end

local function release()
  local state = read_state()
  state.busy_until = nil
  write_state(state)
  running = false
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

local function run(cmd, on_exit)
  local ok, err = pcall(
    vim.system,
    cmd,
    { text = true, timeout = actions.TIMEOUT_MS },
    vim.schedule_wrap(function(result)
      on_exit(result.code == 0)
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
    run(login.login, function(ok)
      record(login.name, ok)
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
  local state = read_state()
  if not opts.force and actions.locked(state, os.time()) then
    return
  end
  running = true
  state.busy_until = os.time() + actions.LOCK_S
  write_state(state)
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_logins",
    title = "Logins",
    message = "Checking what the day needs",
  })
  walk(logins, opts, task)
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
      return vim.list_extend({ "Logins", "" }, actions.rows(logins, last, os.time()))
    end,
  }
end

function M.setup()
  vim.api.nvim_create_user_command("Login", function()
    M.ensure({ force = true })
  end, { desc = "Run the logins the day needs" })
  vim.defer_fn(M.ensure, START_DELAY_MS)
end

return M
