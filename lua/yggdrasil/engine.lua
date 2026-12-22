-- Observe setup and actual deferred work. No permanent sampling timer.
---@class YggdrasilModuleStatus
---@field ms number
---@field ok boolean
---@field error? string

local M = {
  ---@type table<string, YggdrasilModuleStatus>
  modules = {},
  marks = {},
  events = {},
}
local started = vim.uv.hrtime()
function M.mark(name)
  M.marks[name] = (vim.uv.hrtime() - started) / 1e6
end
--- Publishes a documented event if its required fields are present.
---@param name string
---@param data table
---@return boolean
function M.emit(name, data)
  local valid, problem = require("yggdrasil.events").validate(name, data)
  if not valid then
    vim.schedule(function()
      vim.notify(problem or "Invalid engine event", vim.log.levels.ERROR, { title = "Engine" })
    end)
    return false
  end
  M.events[name] = (M.events[name] or 0) + 1
  local ok, err = pcall(
    vim.api.nvim_exec_autocmds,
    "User",
    { pattern = "Yggdrasil" .. name, modeline = false, data = data }
  )
  if not ok then
    vim.schedule(function()
      vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Engine" })
    end)
  end
  return ok
end
--- Starts a registered module once, and records why it could not start.
---@param name string
---@return boolean, string?
function M.load(name)
  local previous = M.modules[name]
  if previous then
    return previous.ok, previous.error
  end
  local registry = require("yggdrasil.modules")
  if #registry.unknown({ name }) > 0 then
    return false, "Unknown module: " .. name
  end
  for _, dependency in ipairs(registry.dependencies(name)) do
    if not (M.modules[dependency] and M.modules[dependency].ok) then
      local problem = "Requires " .. dependency
      M.modules[name] = { ms = 0, ok = false, error = problem }
      return false, problem
    end
  end
  local before = vim.uv.hrtime()
  local ok, err = xpcall(function()
    require("yggdrasil." .. name).setup()
  end, debug.traceback)
  M.modules[name] = { ms = (vim.uv.hrtime() - before) / 1e6, ok = ok, error = err }
  return ok, err
end

--- Stops an opted-in module, only after its cleanup succeeds.
---@param name string
---@return boolean, string?
function M.stop(name)
  local registry = require("yggdrasil.modules")
  if not registry.MANAGED[name] then
    return false, "Module requires an editor restart: " .. name
  end
  local status = M.modules[name]
  if not status then
    return true
  end
  if not status.ok then
    return false, "Cannot stop a partially initialized module"
  end
  for dependent, info in pairs(M.modules) do
    if info.ok and vim.tbl_contains(registry.dependencies(dependent), name) then
      return false, "Still required by " .. dependent
    end
  end
  local ok, err = xpcall(function()
    local module = package.loaded["yggdrasil." .. name]
    assert(module and type(module.teardown) == "function", "Missing teardown")
    module.teardown()
  end, debug.traceback)
  if not ok then
    return false, err
  end
  M.modules[name] = nil
  return true
end

--- Starts a module that supports live lifecycle management.
---@param name string
---@return boolean, string?
function M.start(name)
  if not require("yggdrasil.modules").MANAGED[name] then
    return false, "Module requires normal engine setup: " .. name
  end
  return M.load(name)
end

--- Returns setup state without loading a module or exposing mutable engine state.
---@return table<string, { ms: number, ok: boolean, error: string? }>
function M.status()
  return vim.deepcopy(M.modules)
end

local durations = {}
function M.duration(label, start, failed)
  local ms = (vim.uv.hrtime() - start) / 1e6
  local row = durations[label] or { count = 0, peak = 0, errors = 0 }
  row.count, row.last, row.peak = row.count + 1, ms, math.max(row.peak, ms)
  if failed then
    row.errors = row.errors + 1
  end
  durations[label] = row
end
function M.report()
  local rows = {}
  for name, info in pairs(M.modules) do
    table.insert(rows, { name = name, ms = info.ms, ok = info.ok })
  end
  table.sort(rows, function(a, b)
    return a.ms > b.ms
  end)
  local lines = {
    ("  %d modules   ·   Lua %.1f MiB   ·   process %.1f MiB"):format(
      #rows,
      collectgarbage("count") / 1024,
      (vim.uv.resident_set_memory() or 0) / 1048576
    ),
    "",
    "  STARTUP    ms since engine load",
  }
  for _, name in ipairs({ "Setup", "UIEnter", "VeryLazy", "DeferredReady", "LspAttach" }) do
    local elapsed = M.marks[name]
    table.insert(
      lines,
      ("  %-24s %s"):format(name, elapsed and ("%.2f ms"):format(elapsed) or "—")
    )
  end
  local counts = require("yggdrasil.motion").counts
  if counts then
    local active, ambient = counts()
    table.insert(lines, ("  Motion   %d tweens    %d ambient loops"):format(active, ambient))
  end
  local portrait = package.loaded["yggdrasil.hud.portrait"]
  if portrait and portrait.stats then
    local stats = portrait.stats()
    table.insert(
      lines,
      ("  Portraits   %d cached · %.0f KiB · %d hits · %d misses · %d evicted"):format(
        stats.count,
        stats.bytes / 1024,
        stats.hits,
        stats.misses,
        stats.evictions
      )
    )
  end
  local progress = package.loaded["yggdrasil.progress"]
  table.insert(
    lines,
    ("  Active operations   %d"):format(progress and progress.count and progress.count() or 0)
  )
  for _, name in ipairs(vim.fn.sort(vim.tbl_keys(durations))) do
    local stat = durations[name]
    table.insert(
      lines,
      ("  %s   %.1f ms last   %.1f peak   %d runs   %d errors"):format(
        name,
        stat.last,
        stat.peak,
        stat.count,
        stat.errors
      )
    )
  end
  local voice = require("yggdrasil.voice.studio.store").ledger()
  local budget = require("yggdrasil.voice.studio.actions.budget")
  local rate =
    budget.hit_rate(budget.week_stats(voice, budget.week_of(os.date("*t") --[[@as osdate]])))
  table.insert(
    lines,
    ("  Voice    %s    %.3f USD today    %s cached"):format(
      voice.mode,
      voice.spent or 0,
      rate and rate .. "%" or "—"
    )
  )
  table.insert(lines, "")
  table.insert(lines, "  EVENTS")
  for _, key in ipairs(vim.fn.sort(vim.tbl_keys(M.events))) do
    table.insert(lines, ("  %-24s %d"):format(key, M.events[key]))
  end
  table.insert(lines, "")
  table.insert(lines, "  MODULE                     SETUP")
  for _, entry in ipairs(rows) do
    table.insert(
      lines,
      ("  %-24s %8.3f ms  %s"):format(entry.name, entry.ms, entry.ok and "" or "FAILED")
    )
  end
  return lines
end
-- Sample only while the inspector is visible. Delay includes main-loop scheduling.
local function sample(win, buf)
  local delays = {}
  local cpu, wall = os.clock(), vim.uv.hrtime()
  local function tick()
    local start = vim.uv.hrtime()
    vim.defer_fn(function()
      local late = (vim.uv.hrtime() - start) / 1e6 - 20
      local api = vim.api
      if not api.nvim_win_is_valid(win) or api.nvim_win_get_buf(win) ~= buf then
        return
      end
      delays[#delays + 1] = math.max(0, late)
      if #delays < 25 then
        return tick()
      end
      table.sort(delays)
      local usage = (os.clock() - cpu) * 1e11 / (vim.uv.hrtime() - wall)
      local line = ("  Loop delay    median %.2f ms    p95 %.2f ms    CPU %.1f%%"):format(
        delays[13],
        delays[24],
        usage
      )
      vim.bo[buf].modifiable = true
      api.nvim_buf_set_lines(buf, 1, 2, false, { line })
      vim.bo[buf].modifiable = false
    end, 20)
  end
  tick()
end
function M.inspect()
  local win, buf = require("yggdrasil.ui.panel").open({
    title = "Engine  ·  Performance",
    lines = M.report(),
    width = 70,
    footer = "r refresh   d time redraw   q close",
    keys = {
      d = function(_, close)
        close()
        local redraw_start = vim.uv.hrtime()
        vim.cmd("redraw!")
        M.duration("Editor redraw", redraw_start)
        M.inspect()
      end,
      r = function(_, close)
        close()
        M.inspect()
      end,
    },
  })
  sample(win, buf)
end
local initialized = false
function M.setup()
  if initialized then
    return
  end
  initialized = true
  local group = vim.api.nvim_create_augroup("yggdrasil_engine", { clear = true })
  for _, event in ipairs({ "UIEnter", "LspAttach", "VeryLazy", "DeferredReady" }) do
    local user = event == "VeryLazy" or event == "DeferredReady"
    vim.api.nvim_create_autocmd(user and "User" or event, {
      group = group,
      once = true,
      pattern = user and (event == "VeryLazy" and event or "YggdrasilDeferredReady") or nil,
      callback = function()
        M.mark(event)
      end,
    })
  end
  vim.api.nvim_create_user_command(
    "YggPerformance",
    M.inspect,
    { desc = "Inspect startup and module timings" }
  )
end
return M
