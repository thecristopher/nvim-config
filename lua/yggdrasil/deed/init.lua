-- Celebrates a new PR for what it solved: the character speaks to the kind of work it ships (a fix,
-- a feature, a release or polish) and names what it did, and the banner grows with the change.
-- What it solved comes from the PR draft (KIND and DEED), its size from git diff --shortstat.
local actions = require("yggdrasil.deed.actions")

local M = {}

---@class Deed
---@field kind? string the KIND the draft answered
---@field deed? string what the work solved, in a few words
---@field stat? string git diff --shortstat of the PR

---The size a PR's shortstat reads as.
---@param stat string|nil
---@return string size
function M.size(stat)
  return actions.size(actions.shortstat(stat))
end

---How a new PR is celebrated: the character's moment for its kind of work, when the draft said
---what it solved and the character has words for it, and the banner it earns.
---@param deed Deed
---@param branch string
---@return { moment: string, vars: table }|nil celebration nil when the caller says its usual line
---@return string banner
function M.plan(deed, branch)
  local kind = actions.kind(deed.kind, branch)
  local banner = actions.banner(kind, M.size(deed.stat))
  local moment = actions.moment(kind)
  if not (deed.deed and require("yggdrasil.voice").can_say(moment)) then
    return nil, banner
  end
  return { moment = moment, vars = { deed = deed.deed } }, banner
end

return M
