-- Weekly story gates stay in actions. A bond records only earned gains across weeks.
local actions = require("yggdrasil.approval.actions")
local M = { thresholds = { 30, 90, 200 } }

local function record(bond, week)
  for i, points in ipairs(M.thresholds) do
    if bond.affinity >= points then
      bond.unlocked[i] = bond.unlocked[i] or week
    end
  end
  local state = bond.weekly
  for _, key in ipairs({ "doubted", "turned", "devoted" }) do
    if state[key] or (key == "turned" and state.fate == "turned") then
      bond.first[key] = bond.first[key] or week
    end
  end
end

local function archive(saved)
  if saved and saved.version == 2 then
    return saved
  end
  assert(not (saved and saved.version), "Unknown approval save version")
  local root = { version = 2, roles = {}, endings = saved and saved.endings }
  if saved and saved.role then
    local bond = {
      weekly = saved,
      affinity = math.max(0, saved.points - (saved.head_start or 0)),
      unlocked = {},
      first = {},
    }
    record(bond, saved.week)
    root.roles[saved.role] = bond
  end
  return root
end

function M.read(saved, week, role)
  local root = archive(saved)
  local bond = root.roles[role.key] or { affinity = 0, unlocked = {}, first = {} }
  local state = actions.current(bond.weekly or { endings = root.endings }, week, role.key, role.arc)
  return state, bond, root
end

function M.update(saved, week, role, change)
  local state, bond, root = M.read(saved, week, role)
  if bond.weekly and bond.weekly.week > week then
    return
  end
  local before = state.points
  local updated, result = change(state)
  if not updated then
    return
  end
  bond.weekly = updated
  bond.affinity = bond.affinity + math.max(0, updated.points - before)
  record(bond, week)
  root.roles[role.key] = bond
  return root, result
end

return M
