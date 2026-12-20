-- Optional task outcomes, not commands, terminal output or project paths.
local M = {}
M.LIMIT = 200
M.PATH = vim.fn.stdpath("state") .. "/yggdrasil_task_journal.json"

--- Adds a validated outcome to the bounded journal.
---@param data table
---@param entry table
---@return table
function M.record(data, entry)
  local entries = { entry }
  for _, old in ipairs(type(data.entries) == "table" and data.entries or {}) do
    if #entries >= M.LIMIT then
      break
    end
    if
      type(old) == "table"
      and type(old.project) == "string"
      and type(old.name) == "string"
      and type(old.at) == "number"
      and type(old.status) == "string"
      and type(old.ms) == "number"
    then
      table.insert(
        entries,
        { project = old.project, name = old.name, at = old.at, status = old.status, ms = old.ms }
      )
    end
  end
  return { version = 1, entries = entries }
end

--- Selects metadata only for the active project's hashed path.
---@param data table
---@param project string
---@return table[]
function M.for_project(data, project)
  local entries = {}
  for _, entry in ipairs(type(data.entries) == "table" and data.entries or {}) do
    if
      type(entry) == "table"
      and entry.project == project
      and type(entry.name) == "string"
      and type(entry.at) == "number"
      and type(entry.status) == "string"
      and type(entry.ms) == "number"
      and entry.at == math.floor(entry.at)
      and entry.at >= 0
      and entry.at <= 253402300799
      and entry.ms >= 0
      and entry.ms < math.huge
    then
      table.insert(entries, entry)
    end
  end
  return entries
end

function M.enabled()
  return vim.g.yggdrasil_task_history == true
end

function M.save(dir, name, status, ms)
  if not M.enabled() then
    return
  end
  local entry = {
    project = vim.fn.sha256(dir),
    name = name:sub(1, 80),
    at = os.time(),
    status = status,
    ms = math.floor(ms),
  }
  require("yggdrasil.state").update(M.PATH, function(data)
    return M.record(data, entry)
  end, function(ok)
    if not ok then
      vim.notify("Could not write task history", vim.log.levels.WARN)
    end
  end)
end

function M.open(dir)
  if not M.enabled() then
    return vim.notify("Set vim.g.yggdrasil_task_history = true to enable the journal")
  end
  local data = require("yggdrasil.utils").read_json_state(M.PATH) or {}
  local lines = { "  Completed tasks · metadata only", "" }
  for _, entry in ipairs(M.for_project(data, vim.fn.sha256(dir))) do
    table.insert(
      lines,
      ("  %s  %s  %s  %.1fs"):format(
        os.date("%Y-%m-%d %H:%M", entry.at),
        vim.fn.strtrans(entry.name),
        vim.fn.strtrans(entry.status),
        entry.ms / 1000
      )
    )
  end
  if #lines == 2 then
    table.insert(lines, "  No recorded tasks for this project.")
  end
  require("yggdrasil.ui.panel").open({
    title = "Task journal",
    lines = lines,
    width = 100,
    footer = "q close",
  })
end

-- Clear all persisted task metadata, without affecting running tasks.
function M.clear()
  require("yggdrasil.state").update(M.PATH, function()
    return { version = 1, entries = {} }
  end, function(ok)
    vim.notify(
      ok and "Task journal cleared" or "Could not clear task journal",
      ok and vim.log.levels.INFO or vim.log.levels.WARN
    )
  end)
end

return M
