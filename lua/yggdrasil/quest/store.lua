-- The open quests, one record per ticket, shared by every nvim. A record goes away with its quest.
local M = {}

local SPACE = "quest"

local function memory()
  return require("yggdrasil.memory")
end

--- Every open quest by ticket key.
---@return table<string, QuestRecord>
function M.all()
  return memory().all(SPACE)
end

---@param key string
---@return QuestRecord|nil
function M.get(key)
  return memory().get(SPACE, key)
end

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

--- Changes one record over whatever any nvim left in it.
---@param key string
---@param change fun(record: QuestRecord|nil): QuestRecord|false|nil the new record, nil removes it and false leaves it. It may run again
---@param done? fun(record: QuestRecord|nil) told the record written, nil when nothing was
function M.update(key, change, done)
  memory().update(SPACE, key, change, function(record)
    changed()
    if done then
      done(record)
    end
  end)
  changed()
end

-- what belongs to the step it is on, and to the nvim that has it
local function without_step(record)
  record.analysis, record.pid = nil, nil
  return record
end

--- Moves a quest to a stage, keeping what the next ones need.
---@param key string
---@param stage QuestStage
---@param fields? table
---@param done? fun(record: QuestRecord|nil)
function M.advance(key, stage, fields, done)
  M.update(key, function(record)
    local current = record and record.stage == stage and record or nil
    local at = current and current.at or os.time()
    local kept = current or without_step(record or {})
    return vim.tbl_extend("force", kept, fields or {}, { stage = stage, at = at })
  end, done)
end

--- Ends a quest.
---@param key string
function M.remove(key)
  M.update(key, function()
    return nil
  end)
end

return M
