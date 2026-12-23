-- The open quests, one record per ticket, shared by every nvim. A record goes away with its quest.
local M = {}

local function path()
  return vim.fn.stdpath("state") .. "/yggdrasil_quests.json"
end

--- Every open quest by ticket key.
---@return table<string, QuestRecord>
function M.all()
  return require("yggdrasil.utils").read_json_state(path()) or {}
end

---@param key string
---@return QuestRecord|nil
function M.get(key)
  return M.all()[key]
end

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

--- Changes one record, reading it again first since another nvim may have written it.
---@param key string
---@param change fun(record: QuestRecord|nil): QuestRecord|false|nil the new record, nil removes it and false leaves it
---@param done? fun(record: QuestRecord|nil) told the record written, nil when nothing was
function M.update(key, change, done)
  require("yggdrasil.state").update(path(), function(all)
    local record = change(all[key] and vim.deepcopy(all[key]))
    if record == false then
      return nil
    end
    all[key] = record
    -- an empty Lua table would be written as a list
    return next(all) and all or vim.empty_dict(), record
  end, function(ok, record)
    if not ok then
      vim.notify("Could not save the quest of " .. key, vim.log.levels.WARN, { title = "Quest" })
    end
    changed()
    if done then
      done(ok and record or nil)
    end
  end)
end

--- Moves a quest to a stage, keeping what it knew.
---@param key string
---@param stage QuestStage
---@param fields? table
---@param done? fun(record: QuestRecord|nil)
function M.advance(key, stage, fields, done)
  M.update(key, function(record)
    local at = record and record.stage == stage and record.at or os.time()
    return vim.tbl_extend("force", record or {}, fields or {}, { stage = stage, at = at })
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
