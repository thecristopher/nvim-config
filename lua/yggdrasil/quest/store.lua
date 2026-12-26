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
  record.analysis, record.pid, record.began = nil, nil, nil
  return record
end

local function moved(record, stage, fields)
  local current = record and record.stage == stage and record or nil
  local at = current and current.at or os.time()
  local kept = current or without_step(record or {})
  return vim.tbl_extend("force", kept, fields or {}, { stage = stage, at = at })
end

--- Moves a quest to a stage, keeping what the next ones need.
---@param key string
---@param stage QuestStage
---@param fields? table
---@param done? fun(record: QuestRecord|nil)
function M.advance(key, stage, fields, done)
  M.update(key, function(record)
    return moved(record, stage, fields)
  end, done)
end

--- Moves a quest to a stage and holds it for this nvim, unless another living one has it.
---@param key string
---@param stage QuestStage
---@param fields? table
---@param done fun(record: QuestRecord|nil) nil when another nvim has it
function M.take(key, stage, fields, done)
  local common = require("yggdrasil.quest.common")
  M.update(key, function(record)
    if record and common.elsewhere(record) then
      return false
    end
    local taken = moved(record, stage, fields)
    taken.pid = vim.uv.os_getpid()
    return taken
  end, done)
end

--- Lets go of a stage this nvim holds, so any other can go on with it.
---@param key string
---@param stage QuestStage
function M.release(key, stage)
  M.update(key, function(record)
    if not record or record.stage ~= stage or record.pid ~= vim.uv.os_getpid() then
      return false
    end
    record.pid = nil
    return record
  end)
end

--- Leaves a stage behind in a record that goes to another one.
---@param record QuestRecord
---@param stage QuestStage
---@return QuestRecord
function M.enter(record, stage)
  return moved(record, stage)
end

--- Ends a quest.
---@param key string
function M.remove(key)
  M.update(key, function()
    return nil
  end)
end

return M
