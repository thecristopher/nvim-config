-- How the week's character warms up to you: approval earned by real work moves her through the
-- stages of her arc, and a few scenes mark the turns. Pure logic only.
local M = {}

-- what each moment is worth, the ones not listed leave her unmoved
M.DELTAS = {
  quest_delegated = 3,
  quest_reviewed = 3,
  quest_resolved = 2,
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
  ticket_analyzed = 4,
  ticket_implemented = 6,
  pr_reviewed = 4,
  revived = -6,
  -- the rest of the day in the editor: a feat kept forever and a focus block seen through
  feat_unlocked = 3,
  expedition_done = 4,
  -- what she did herself as Claude: a long turn that ends well, a turn that fails, the suites she ran
  claude_wrapped = 2,
  claude_failed = -2,
  claude_tests_passed = 1,
  claude_tests_failed = -1,
}

-- every arc walks these stages in order: guarded, thawing as she doubts, turned once her scene
-- plays, and devoted at the end of the road
M.STAGES = { "guarded", "thawing", "turned", "devoted" }

-- the scenes an arc plays at most once a week, each a moment of the stage it opens or plays in.
-- Doubting opens thawing, sealed is the week that ends before she turns, last call warns on Friday
-- afternoon that it is about to, and the recalled ones open a new week remembering how the last
-- one ended with the same character
M.SCENES = {
  "doubting",
  "turned",
  "devoted",
  "sealed",
  "last_call",
  "recalled_devoted",
  "recalled_turned",
  "recalled_sealed",
}

-- the hour of Friday from which a week she has not turned in gets its last call
M.LAST_CALL_HOUR = 15

-- approval never sinks below this, so one bad day can always be climbed back from
M.FLOOR = -40

-- what she keeps of how last week ended, as a share of the line where she starts to doubt: half
-- the way there after a devoted week, a quarter after a turned one, nothing after a sealed one
M.HEAD_START = { devoted = 0.5, turned = 0.25 }

---@class ApprovalArc
---@field doubt_at integer approval where she starts to doubt
---@field turn_at integer approval that plays her turning scene
---@field devoted_at integer approval, once turned, where she gives herself to you
---@field deltas? table<string, integer> what she values over M.DELTAS, by moment
---@field turn_needs? string[] moments, any of them, she must witness this week before she turns

---@class ApprovalState
---@field week string the week's Monday as YYYY-MM-DD
---@field role string franchise/region of the character
---@field points integer
---@field fate? "turned"|"sealed"
---@field devoted? boolean
---@field doubted? boolean the doubting scene already played
---@field warned? boolean the last call already played
---@field last? "devoted"|"turned"|"sealed" how last week ended with this character
---@field recalled? boolean the new week already remembered the last one
---@field endings? table<string, string> how each character's last week ended, by role
---@field history? table<string, table<string, integer>> moments witnessed, by day and moment
---@field head_start? integer the approval the week started with, from how the last one ended
---@field chose? table<string, ApprovalChosen> the answer given to a scene this week, by scene

---@class ApprovalChoice
---@field answer string what Cris says
---@field delta integer what the answer moves her approval by
---@field reply string what she says back

---@class ApprovalChosen
---@field index integer which answer, in the scene's list
---@field answer string
---@field delta integer

---A clean start for a character's week.
---@param week string
---@param role string
---@return ApprovalState
function M.fresh(week, role)
  return { week = week, role = role, points = 0 }
end

---How a week ended with her: devoted, turned or sealed, nil when it ended with no fate.
---@param state ApprovalState
---@return "devoted"|"turned"|"sealed"|nil
function M.ending(state)
  if state.devoted then
    return "devoted"
  end
  return state.fate
end

-- how every character's last week with you ended, by role, the saved week's own ending included
-- once that week is over, so characters taking turns each remember their own. A week that ended
-- before she turned is sealed even when nvim never opened on the weekend to seal it
local function endings_after(saved, week)
  local endings = vim.deepcopy(type(saved.endings) == "table" and saved.endings or {})
  if saved.role and (saved.week or "") < week then
    endings[saved.role] = M.ending(saved) or "sealed"
  end
  return endings
end

---What a moment is worth to the character of an arc: her own value when she has one, the shared
---one otherwise.
---@param moment string like trial_passed
---@param arc ApprovalArc
---@return integer|nil delta nil when the moment leaves her unmoved
function M.delta(moment, arc)
  local own = (arc.deltas or {})[moment]
  if own ~= nil then
    return own
  end
  return M.DELTAS[moment]
end

---How many times a moment was witnessed this week.
---@param state ApprovalState
---@param moment string
---@return integer
function M.times(state, moment)
  local count = 0
  for _, moments in pairs(state.history or {}) do
    count = count + (moments[moment] or 0)
  end
  return count
end

---Whether the week gave her what she needs before she turns, always true for an arc that needs
---nothing.
---@param state ApprovalState
---@param arc ApprovalArc
---@return boolean
function M.ready_to_turn(state, arc)
  if not arc.turn_needs then
    return true
  end
  for _, moment in ipairs(arc.turn_needs) do
    if M.times(state, moment) > 0 then
      return true
    end
  end
  return false
end

---Whether a moment counts for her at all: it moves her approval or her arc waits for it.
---@param moment string
---@param arc ApprovalArc
---@return boolean
function M.counts(moment, arc)
  return M.delta(moment, arc) ~= nil or vim.tbl_contains(arc.turn_needs or {}, moment)
end

-- counts a moment on its day, so the week shows where her approval came from
local function record(state, moment, day)
  state.history = state.history or {}
  local moments = state.history[day] or {}
  moments[moment] = (moments[moment] or 0) + 1
  state.history[day] = moments
end

---The approval a week starts with after the last one ended a certain way with her, zero after a
---sealed week or none at all.
---@param last "devoted"|"turned"|"sealed"|nil how last week ended with this character
---@param arc ApprovalArc|nil
---@return integer
function M.head_start(last, arc)
  local share = M.HEAD_START[last or ""]
  if not (share and arc) then
    return 0
  end
  return math.floor(arc.doubt_at * share)
end

---The saved state when it belongs to this week and this character, a clean start otherwise. A
---clean start remembers how the character's last week with you ended, even when another
---character took the weeks in between, and starts with the head start that ending earned.
---@param saved table|nil what the state file held
---@param week string
---@param role string
---@param arc? ApprovalArc the character's arc, for the head start
---@return ApprovalState
function M.current(saved, week, role, arc)
  if type(saved) == "table" and saved.week == week and saved.role == role then
    return saved
  end
  local state = M.fresh(week, role)
  if type(saved) == "table" then
    state.endings = endings_after(saved, week)
    state.last = state.endings[role]
  end
  local head_start = M.head_start(state.last, arc)
  if head_start > 0 then
    state.points = head_start
    state.head_start = head_start
  end
  return state
end

---The answers Cris may give to a scene at a stage of her arc, nil when the scene asks nothing.
---@param choices table|nil the lore's choices, by region, stage and scene
---@param region string
---@param stage string
---@param scene string like last_call
---@return ApprovalChoice[]|nil
function M.choices_for(choices, region, stage, scene)
  local list = (((choices or {})[region] or {})[stage] or {})[scene]
  if not list or #list == 0 then
    return nil
  end
  return list
end

---Whether a scene still waits for an answer this week.
---@param state ApprovalState
---@param scene string
---@return boolean
function M.can_choose(state, scene)
  return (state.chose or {})[scene] == nil
end

-- whether a scene that asks something already played this week
local PLAYED = {
  last_call = function(state)
    return state.warned == true
  end,
  turned = function(state)
    return state.fate == "turned"
  end,
  doubting = function(state)
    return state.doubted == true
  end,
}

---The scene still waiting for an answer: it played this week, her stage has answers for it and
---none was given. A sealed week asks nothing anymore.
---@param state ApprovalState
---@param arc ApprovalArc
---@param choices table|nil the lore's choices
---@param region string
---@param only? string look at this scene alone, any of them by default
---@return string|nil scene
---@return ApprovalChoice[]|nil choices
function M.pending(state, arc, choices, region, only)
  if state.fate == "sealed" then
    return nil
  end
  local stage = M.stage(state, arc)
  for _, scene in ipairs(only and { only } or { "last_call", "turned", "doubting" }) do
    local list = M.choices_for(choices, region, stage, scene)
    local played = PLAYED[scene]
    if list and played and played(state) and M.can_choose(state, scene) then
      return scene, list
    end
  end
  return nil
end

---Gives an answer to a scene: moves her approval by what it is worth and keeps it, once a week.
---@param state ApprovalState
---@param scene string like last_call
---@param choice ApprovalChoice
---@param index integer which answer, in the scene's list
---@return ApprovalState state the same one when the scene was already answered
function M.choose(state, scene, choice, index)
  if not M.can_choose(state, scene) then
    return state
  end
  local next_state = vim.deepcopy(state)
  next_state.points = math.max(M.FLOOR, next_state.points + choice.delta)
  next_state.chose = next_state.chose or {}
  next_state.chose[scene] = { index = index, answer = choice.answer, delta = choice.delta }
  return next_state
end

-- the scene approval just reached, nil when it opened none
local function scene_reached(state, arc)
  if not state.fate and state.points >= arc.turn_at and M.ready_to_turn(state, arc) then
    return "turned"
  end
  if not state.fate and not state.doubted and state.points >= arc.doubt_at then
    return "doubting"
  end
  if state.fate == "turned" and not state.devoted and state.points >= arc.devoted_at then
    return "devoted"
  end
  return nil
end

---Adds what a moment is worth and counts it on its day, opening no scene: what Claude's hooks count
---outside the editor, whose scenes play once the editor settles them.
---@param state ApprovalState
---@param moment string like trial_passed
---@param arc ApprovalArc
---@param day string YYYY-MM-DD
---@return ApprovalState state the new state, the same one when the moment does not count
function M.tally(state, moment, arc, day)
  if not M.counts(moment, arc) then
    return state
  end
  local next_state = vim.deepcopy(state)
  next_state.points = math.max(M.FLOOR, next_state.points + (M.delta(moment, arc) or 0))
  record(next_state, moment, day)
  return next_state
end

---Opens the scene her approval reached and marks it played, if any. A sealed week never turns.
---@param state ApprovalState
---@param arc ApprovalArc
---@return ApprovalState state
---@return string|nil scene doubting, turned or devoted when one is due
function M.settle(state, arc)
  local scene = scene_reached(state, arc)
  if not scene then
    return state, nil
  end
  local next_state = vim.deepcopy(state)
  if scene == "doubting" then
    next_state.doubted = true
  elseif scene == "turned" then
    next_state.fate = "turned"
    next_state.doubted = true
  elseif scene == "devoted" then
    next_state.devoted = true
  end
  return next_state, scene
end

---Adds what a moment is worth, counts it on its day and tells which scene it opened, if any. A
---sealed week still counts the points, but she never turns.
---@param state ApprovalState
---@param moment string like trial_passed
---@param arc ApprovalArc
---@param day string YYYY-MM-DD
---@return ApprovalState state the new state
---@return string|nil scene doubting, turned or devoted when this moment crossed its line
function M.witness(state, moment, arc, day)
  if not M.counts(moment, arc) then
    return state, nil
  end
  return M.settle(M.tally(state, moment, arc, day), arc)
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

---Gives her last call on Friday afternoon, once, while the week has no fate yet.
---@param state ApprovalState
---@param weekday integer from os.date("%w"), Sunday is 0 and Friday 5
---@param hour integer from os.date("%H"), 0 to 23
---@return ApprovalState state
---@return string|nil scene last_call when it is due just now
function M.last_call(state, weekday, hour)
  if state.fate or state.warned or weekday ~= 5 or hour < M.LAST_CALL_HOUR then
    return state, nil
  end
  local next_state = vim.deepcopy(state)
  next_state.warned = true
  return next_state, "last_call"
end

---Remembers how last week ended, once, at the start of a new week with the same character.
---@param state ApprovalState
---@return ApprovalState state
---@return string|nil scene recalled_devoted, recalled_turned or recalled_sealed when due
function M.recall(state)
  if not state.last or state.recalled then
    return state, nil
  end
  local next_state = vim.deepcopy(state)
  next_state.recalled = true
  return next_state, "recalled_" .. state.last
end

---The scenes the clock brings at startup, in the order they play: last week remembered, Friday's
---last call and Saturday's seal, each only when due.
---@param state ApprovalState
---@param weekday integer from os.date("%w"), Sunday is 0
---@param hour integer from os.date("%H"), 0 to 23
---@return ApprovalState state with every scene played marked
---@return string[] scenes empty when none is due
function M.clock_scenes(state, weekday, hour)
  local scenes = {}
  local recalled, last_call, sealed
  state, recalled = M.recall(state)
  state, last_call = M.last_call(state, weekday, hour)
  state, sealed = M.seal(state, weekday)
  for _, scene in ipairs({ recalled or false, last_call or false, sealed or false }) do
    if scene then
      table.insert(scenes, scene)
    end
  end
  return state, scenes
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

---What the statusline counts: her approval and the next line it has to reach, only the approval
---once there is no line left.
---@param state ApprovalState
---@param arc ApprovalArc
---@return string like "14/30"
function M.meter(state, arc)
  local next_line = M.next_line(state, arc)
  if next_line then
    return ("%d/%d"):format(state.points, next_line)
  end
  return tostring(state.points)
end

---The moment she still waits for once her approval reached the turn, nil when nothing holds her
---back.
---@param state ApprovalState
---@param arc ApprovalArc
---@return string[]|nil moments any of which would turn her, like boss_felled
function M.waiting_on(state, arc)
  if state.fate or state.points < arc.turn_at or M.ready_to_turn(state, arc) then
    return nil
  end
  return arc.turn_needs
end

---What each day of the week was worth to her, oldest first, as she values the moments today.
---@param state ApprovalState
---@param arc ApprovalArc
---@return { day: string, points: integer }[]
function M.by_day(state, arc)
  local days = {}
  for day, moments in pairs(state.history or {}) do
    local points = 0
    for moment, count in pairs(moments) do
      points = points + (M.delta(moment, arc) or 0) * count
    end
    table.insert(days, { day = day, points = points })
  end
  table.sort(days, function(a, b)
    return a.day < b.day
  end)
  return days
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
