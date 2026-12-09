-- The week's boss ladder: one boss a day, each harder than the last, and your own health, which
-- failures cut deeper as the week goes and successes mend. Falling to zero is a death, never a
-- block: you are revived at once. Pure logic only.
local M = {}

-- the health you start every day with, and come back with after a death
M.MAX = 100

-- what each failure costs on the ladder's first rung
M.HITS = {
  trial_failed = 12,
  ci_failed = 20,
  solve_failed = 4,
}

-- what each success mends
M.HEALS = {
  trial_passed = 8,
  ci_passed = 12,
  conflicts_cleared = 10,
  woke = 15,
  boss_felled = 20,
  shipped_fix = 25,
  shipped_feature = 25,
  shipped_release = 40,
  shipped_polish = 20,
}

-- how much harder each rung hits than the first, so Friday's boss hits twice as hard as Monday's
M.RUNG_FURY = 0.25

-- how much more the character mends you as her arc warms (yggdrasil/approval)
M.CARE = { guarded = 1, thawing = 1.1, turned = 1.25, devoted = 1.5 }

---The rung of the ladder a weekday stands on: Monday the first, Friday the fifth, and the weekend
---on the last one.
---@param weekday integer from os.date("%w"), Sunday is 0
---@param count integer bosses on the ladder
---@return integer rung from 1 to count
function M.rung(weekday, count)
  if weekday == 0 or weekday == 6 then
    return count
  end
  return math.min(weekday, count)
end

---The boss guarding a weekday on a ladder.
---@param ladder string[] bosses from the first rung to the last
---@param weekday integer from os.date("%w")
---@return string
function M.boss(ladder, weekday)
  return ladder[M.rung(weekday, #ladder)]
end

---@class LadderState
---@field day string YYYY-MM-DD
---@field health integer
---@field deaths integer
---@field entered? boolean whether today's boss made its entrance

---The saved state when it belongs to today, a fresh day otherwise.
---@param saved table|nil
---@param day string
---@return LadderState
function M.current(saved, day)
  if type(saved) ~= "table" or saved.day ~= day then
    return { day = day, health = M.MAX, deaths = 0 }
  end
  return saved
end

---What a failure costs on a rung.
---@param moment string
---@param rung integer
---@return integer|nil damage nil when the moment is no failure
function M.damage(moment, rung)
  local base = M.HITS[moment]
  if not base then
    return nil
  end
  return math.floor(base * (1 + (rung - 1) * M.RUNG_FURY) + 0.5)
end

---What a success mends with the character's care.
---@param moment string
---@param stage string|nil her stage, nil when she has no arc
---@return integer|nil mended nil when the moment is no success
function M.mend(moment, stage)
  local base = M.HEALS[moment]
  if not base then
    return nil
  end
  return math.floor(base * (M.CARE[stage] or 1) + 0.5)
end

---Applies a moment to your health. A blow that takes the last of it is a death: you are revived at
---full health and the day counts one more.
---@param state LadderState
---@param moment string
---@param rung integer
---@param stage string|nil
---@return LadderState state
---@return integer|nil change negative for a blow, positive for a mend, nil when nothing happened
---@return boolean died
function M.take(state, moment, rung, stage)
  local damage = M.damage(moment, rung)
  local mended = M.mend(moment, stage)
  if not (damage or mended) then
    return state, nil, false
  end
  local next_state = vim.deepcopy(state)
  if mended then
    next_state.health = math.min(M.MAX, next_state.health + mended)
    return next_state, mended, false
  end
  next_state.health = next_state.health - damage
  if next_state.health > 0 then
    return next_state, -damage, false
  end
  next_state.health = M.MAX
  next_state.deaths = next_state.deaths + 1
  return next_state, -damage, true
end

-- how often a blow that leaves you in the same condition still brings a taunt, so the boss talks
-- when it matters instead of at every red test
M.TAUNT_CHANCE = 0.35

---Whether today's boss taunts you after a blow: always when it pushed you into a worse condition,
---now and then otherwise.
---@param before integer health before the blow
---@param after integer health after it
---@param roll number between 0 and 1
---@return boolean
function M.taunts(before, after, roll)
  local order = { fine = 1, hurt = 2, danger = 3 }
  if order[M.condition(after)] > order[M.condition(before)] then
    return true
  end
  return roll < M.TAUNT_CHANCE
end

---The bosses from today's rung to the last, the order their voices are worth caching in.
---@param ladder string[]
---@param weekday integer from os.date("%w")
---@return string[]
function M.ahead(ladder, weekday)
  return vim.list_slice(ladder, M.rung(weekday, #ladder), #ladder)
end

---How the health reads: fine, hurt or near death, for its color.
---@param health integer
---@return string
function M.condition(health)
  if health <= M.MAX * 0.3 then
    return "danger"
  end
  if health <= M.MAX * 0.6 then
    return "hurt"
  end
  return "fine"
end

return M
