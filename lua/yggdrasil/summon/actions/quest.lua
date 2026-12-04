-- Claude's task list staged as a boss fight: when it plans its work with TodoWrite the region's
-- boss walks on, every task done lands a hit and the last one fells it. Pure logic only,
-- yggdrasil/summon/quest.lua plays each step through yggdrasil/boss.
local M = {}

-- a list this short is a chore, not a fight
M.MIN_TASKS = 2

--- How many tasks are left out of how many.
---@param todos { status: string }[]|nil
---@return { total: integer, left: integer }
function M.counts(todos)
  local total, left = 0, 0
  for _, todo in ipairs(todos or {}) do
    total = total + 1
    if todo.status ~= "completed" then
      left = left + 1
    end
  end
  return { total = total, left = left }
end

--- The step of the fight a new task list plays, nil when nothing moved.
---@param before { status: string }[]|nil the list as it was
---@param after { status: string }[]|nil the list Claude just wrote
---@return { from: integer, to: integer, peak: integer }|nil
function M.step(before, after)
  local now = M.counts(after)
  if now.total < M.MIN_TASKS then
    return nil
  end
  local was = M.counts(before)
  -- a new or longer list is a new fight, the boss walks on with every task still standing
  if was.total == 0 or now.total ~= was.total then
    return { from = now.total, to = now.left, peak = now.total }
  end
  if now.left == was.left then
    return nil
  end
  return { from = was.left, to = now.left, peak = now.total }
end

return M
