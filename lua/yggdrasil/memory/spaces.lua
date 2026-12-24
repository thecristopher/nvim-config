-- What each space of the memory holds and for how long. A new kind of thing to remember is one entry here.
local M = {}

---@class MemorySpace
---@field days fun(value: any): integer|nil days it lives since its last change, nil until something removes it

---@type table<string, MemorySpace>
M.ALL = {
  -- open quests end with their ticket. One left halfway through its analysis has nothing to end it
  quest = {
    days = function(record)
      return record.stage == "analyze" and 30 or nil
    end,
  },
  -- commits and PRs that were edited and never sent
  draft = {
    days = function()
      return 30
    end,
  },
  -- older mentions are not read again, so there is nothing left to hide
  dismissed = {
    days = function()
      return require("yggdrasil.queue.actions.feeds").MENTION_DAYS
    end,
  },
}

--- How long a value lives.
---@param space string
---@param value any
---@return integer|nil
function M.days(space, value)
  return assert(M.ALL[space], "unknown memory space " .. space).days(value)
end

return M
