-- How the week's character warms up to you: approval earned by real work moves her through the
-- stages of her arc, and a few scenes mark the turns. Pure logic only.
local M = {}

-- what each moment is worth, the ones not listed leave her unmoved
M.DELTAS = {
  trial_passed = 2,
  trial_failed = -2,
  ci_passed = 3,
  ci_failed = -3,
  committed = 1,
  pushed = 1,
  pr_opened = 5,
  boss_felled = 4,
  conflicts_cleared = 3,
  shipped_fix = 5,
  shipped_feature = 6,
  shipped_release = 8,
  shipped_polish = 4,
  revived = -6,
}

-- every arc walks these stages in order: guarded, thawing as she doubts, turned once her scene
-- plays, and devoted at the end of the road
M.STAGES = { "guarded", "thawing", "turned", "devoted" }

-- the scenes an arc plays at most once a week, each a moment of the stage it opens. Sealed is the
-- week that ends before she turns
M.SCENES = { "turned", "devoted", "sealed" }

-- approval never sinks below this, so one bad day can always be climbed back from
M.FLOOR = -40

---@class ApprovalArc
---@field doubt_at integer approval where she starts to doubt
---@field turn_at integer approval that plays her turning scene
---@field devoted_at integer approval, once turned, where she gives herself to you

---@class ApprovalState
---@field week string the week's Monday as YYYY-MM-DD
---@field role string franchise/region of the character
---@field points integer
---@field fate? "turned"|"sealed"
---@field devoted? boolean

---A clean start for a character's week.
---@param week string
---@param role string
---@return ApprovalState
function M.fresh(week, role)
  return { week = week, role = role, points = 0 }
end

---The saved state when it belongs to this week and this character, a clean start otherwise.
---@param saved table|nil what the state file held
---@param week string
---@param role string
---@return ApprovalState
function M.current(saved, week, role)
  if type(saved) ~= "table" or saved.week ~= week or saved.role ~= role then
    return M.fresh(week, role)
  end
  return saved
end

-- the scene approval just reached, nil when it opened none
local function scene_reached(state, arc)
  if not state.fate and state.points >= arc.turn_at then
    return "turned"
  end
  if state.fate == "turned" and not state.devoted and state.points >= arc.devoted_at then
    return "devoted"
  end
  return nil
end

---Adds what a moment is worth and tells which scene it opened, if any. A sealed week still counts
---the points, but she never turns.
---@param state ApprovalState
---@param moment string like trial_passed
---@param arc ApprovalArc
---@return ApprovalState state the new state
---@return string|nil scene turned or devoted when this moment crossed its line
function M.witness(state, moment, arc)
  local delta = M.DELTAS[moment]
  if not delta then
    return state, nil
  end
  local next_state = vim.deepcopy(state)
  next_state.points = math.max(M.FLOOR, next_state.points + delta)
  local scene = scene_reached(next_state, arc)
  if scene == "turned" then
    next_state.fate = "turned"
  elseif scene == "devoted" then
    next_state.devoted = true
  end
  return next_state, scene
end

---Whether the week is past its Friday, when a character who has not turned stays in the dark.
---@param weekday integer from os.date("%w"), Sunday is 0 and Saturday 6
---@return boolean
function M.past_friday(weekday)
  return weekday == 6 or weekday == 0
end

---Seals the week when Friday went by and she never turned.
---@param state ApprovalState
---@param weekday integer from os.date("%w"), Sunday is 0
---@return ApprovalState state
---@return string|nil scene sealed when it was sealed just now
function M.seal(state, weekday)
  if state.fate or not M.past_friday(weekday) then
    return state, nil
  end
  local next_state = vim.deepcopy(state)
  next_state.fate = "sealed"
  return next_state, "sealed"
end

---The stage of her arc a state puts her in.
---@param state ApprovalState
---@param arc ApprovalArc
---@return string stage one of M.STAGES
function M.stage(state, arc)
  if state.fate == "turned" then
    return state.devoted and "devoted" or "turned"
  end
  if state.fate ~= "sealed" and state.points >= arc.doubt_at then
    return "thawing"
  end
  return "guarded"
end

---The line approval has to reach next, nil once she is devoted or the week is sealed.
---@param state ApprovalState
---@param arc ApprovalArc
---@return integer|nil
function M.next_line(state, arc)
  local stage = M.stage(state, arc)
  if stage == "guarded" and state.fate ~= "sealed" then
    return arc.doubt_at
  end
  if stage == "thawing" then
    return arc.turn_at
  end
  if stage == "turned" then
    return arc.devoted_at
  end
  return nil
end

---A script or voices entry as one stage of it: the stage's own tables over the entry's shared
---ones (its voice, its language). An entry without stages is itself at every stage.
---@param entry table|nil a region's entry in script.lua or voices.lua
---@param stage string|nil
---@return table|nil
function M.staged(entry, stage)
  if not (entry and entry.stages) then
    return entry
  end
  local chosen = entry.stages[stage] or entry.stages[M.STAGES[1]] or {}
  local flat = vim.tbl_extend("force", {}, entry, chosen)
  flat.stages = nil
  flat.stage = stage
  return flat
end

---Every stage of an entry, flattened, for the checks and the cache that must know all of them.
---@param entry table a region's entry in script.lua or voices.lua
---@return { stage: string|nil, entry: table }[]
function M.every_stage(entry)
  if not entry.stages then
    return { { stage = nil, entry = entry } }
  end
  local all = {}
  for _, stage in ipairs(M.STAGES) do
    if entry.stages[stage] then
      table.insert(all, { stage = stage, entry = M.staged(entry, stage) })
    end
  end
  return all
end

return M
