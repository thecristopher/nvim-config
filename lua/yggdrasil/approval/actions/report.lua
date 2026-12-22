-- The top of the approval panel: how far she is from the next stage and from the next memory, and what
-- moves her most. Pure logic only.
local approval = require("yggdrasil.approval.actions")

local M = {}

M.BAR = 20
M.MOST = 3

local AFTER = { guarded = "thawing", thawing = "turned", turned = "devoted" }

--- A bar filled by how much of the way is done.
---@param points integer
---@param goal integer
---@return string
function M.bar(points, goal)
  local filled = math.floor(M.BAR * math.max(0, math.min(1, points / math.max(1, goal))))
  return ("━"):rep(filled) .. ("─"):rep(M.BAR - filled)
end

local function row(name, points, goal, prize)
  if not goal then
    return ("%-10s%d"):format(name, points)
  end
  return ("%-10s%s  %d of %d, then %s"):format(name, M.bar(points, goal), points, goal, prize)
end

--- The two bars: this week's approval and the affinity that never resets.
---@param state ApprovalState
---@param arc ApprovalArc
---@param affinity integer
---@param unlock integer|nil the affinity that brings the next memory
---@return string[]
function M.progress(state, arc, affinity, unlock)
  local stage = approval.stage(state, arc)
  local name = stage:sub(1, 1):upper() .. stage:sub(2)
  return {
    row(name, state.points, approval.next_line(state, arc), AFTER[stage]),
    row("Affinity", affinity, unlock, "a memory"),
  }
end

--- What earns the most with her, so the panel says how to get closer.
---@param arc ApprovalArc
---@return string like "ticket implemented +6, shipped feature +6"
function M.moved_by(arc)
  local found = {}
  for moment in pairs(vim.tbl_extend("force", approval.DELTAS, arc.deltas or {})) do
    local delta = approval.delta(moment, arc)
    if delta and delta > 0 then
      found[#found + 1] = { moment = moment, delta = delta }
    end
  end
  table.sort(found, function(a, b)
    if a.delta ~= b.delta then
      return a.delta > b.delta
    end
    return a.moment < b.moment
  end)
  return table.concat(
    vim.tbl_map(function(one)
      return ("%s +%d"):format(one.moment:gsub("_", " "), one.delta)
    end, vim.list_slice(found, 1, M.MOST)),
    ", "
  )
end

return M
