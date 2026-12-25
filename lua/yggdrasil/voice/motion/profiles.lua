--- Timing shared by portraits with the same eyelid and breathing poses.
local M = {
  beat = 75,
  order = {
    "neutral",
    "thinking",
    "sleepy",
    "angry",
    "happy",
    "smug",
    "worried",
    "flustered",
    "proud",
    "affectionate",
    "laughing",
    "surprised",
    "daydreaming",
    "ahem",
    "teasing",
  },
  poses = { "neutral", "lowered", "closed", "breath1", "breath2", "breath3", "breath4" },
}

local function rest(beats)
  return { { "neutral", beats } }
end

local function blink(lower, shut, open)
  return { { "lowered", lower }, { "closed", shut }, { "lowered", open } }
end

local function breath(a, b, c, peak, d, e, f)
  return {
    { "breath1", a },
    { "breath2", b },
    { "breath3", c },
    { "breath4", peak },
    { "breath3", d },
    { "breath2", e },
    { "breath1", f },
  }
end

local function quick()
  return breath(2, 2, 2, 3, 2, 2, 3)
end

local function slow()
  return breath(5, 5, 6, 9, 7, 7, 8)
end

-- The first three profiles stay in sync with the original comparison.
local profiles = {
  daydreaming = { rest(4), breath(3, 3, 4, 7, 3, 3, 3), blink(2, 2, 2), rest(8) },
  ahem = { rest(1), blink(1, 1, 1), breath(1, 1, 1, 1, 1, 1, 1), rest(5) },
  teasing = { rest(3), blink(1, 1, 1), rest(2), quick(), rest(12) },
  angry = { rest(3), quick(), rest(4), quick(), rest(9), blink(1, 1, 1), rest(3), quick(), rest(6) },
  happy = {
    rest(6),
    blink(1, 1, 1),
    rest(4),
    quick(),
    rest(9),
    quick(),
    rest(6),
    blink(1, 1, 2),
    rest(8),
  },
  smug = { rest(15), blink(2, 3, 4), rest(7), breath(3, 4, 4, 10, 4, 5, 6), rest(9) },
  worried = {
    rest(6),
    blink(1, 2, 1),
    rest(5),
    quick(),
    rest(4),
    blink(1, 1, 2),
    rest(10),
    breath(2, 3, 3, 6, 3, 4, 5),
    rest(4),
  },
  flustered = {
    rest(3),
    blink(1, 1, 1),
    rest(2),
    blink(1, 1, 1),
    rest(4),
    quick(),
    rest(3),
    quick(),
    rest(2),
    quick(),
    rest(4),
  },
  proud = { rest(5), breath(3, 3, 4, 15, 6, 5, 5), rest(8), blink(1, 2, 2), rest(11) },
  affectionate = { rest(8), blink(2, 3, 3), rest(5), slow(), rest(7), blink(2, 2, 3), rest(6) },
  laughing = {
    rest(3),
    blink(1, 3, 1),
    rest(2),
    quick(),
    rest(2),
    quick(),
    rest(2),
    blink(1, 2, 1),
    rest(3),
    quick(),
    rest(5),
  },
  surprised = {
    rest(18),
    blink(1, 1, 1),
    rest(2),
    blink(1, 1, 1),
    rest(5),
    breath(2, 2, 2, 12, 5, 6, 7),
    rest(6),
  },
  neutral = {
    rest(9),
    blink(1, 1, 1),
    rest(3),
    breath(4, 3, 4, 7, 5, 4, 5),
    rest(5),
    blink(1, 1, 1),
    rest(3),
    blink(1, 1, 1),
    rest(4),
    breath(3, 3, 4, 6, 4, 4, 4),
    rest(3),
  },
  thinking = {
    rest(26),
    breath(3, 3, 3, 9, 4, 4, 4),
    rest(6),
    blink(2, 2, 3),
    rest(27),
  },
  sleepy = {
    rest(4),
    blink(4, 7, 5),
    rest(3),
    breath(5, 5, 6, 9, 7, 7, 8),
    rest(3),
    blink(4, 10, 6),
    rest(3),
  },
}

--- Checks whether a registered expression has a timing profile.
---@param face string
---@return boolean
function M.has(face)
  return profiles[face] ~= nil
end

local kinds = { neutral = "rest", lowered = "blink", breath1 = "breath" }

local function beats(hold, factor)
  return math.max(1, math.floor(hold[2] * factor + 0.5))
end

--- Counts the beats in one cycle with the companion's timing adjustments.
---@param profile string
---@param personality? table
---@return integer
function M.length(profile, personality)
  local total = 0
  for _, gesture in ipairs(profiles[profile] or {}) do
    local kind = kinds[gesture[1][1]]
    local factor = personality and personality[kind] or 1
    for _, hold in ipairs(gesture) do
      total = total + beats(hold, factor)
    end
  end
  return total
end

--- Fits a complete expression into a timed placement without slowing shorter gestures.
---@param profile string
---@param personality? table
---@param duration integer milliseconds
---@return integer
function M.interval(profile, personality, duration)
  local total = M.length(profile, personality)
  return math.min(M.beat, math.max(33, math.floor(duration / math.max(1, total))))
end

--- Resolves a pose from elapsed time, returning to rest after the last hold.
---@param ms number
---@param profile? string
---@param personality? table
---@return string, boolean
function M.pose(ms, profile, personality)
  for _, gesture in ipairs(profiles[profile or "neutral"] or {}) do
    local kind = kinds[gesture[1][1]]
    local factor = personality and personality[kind] or 1
    for _, hold in ipairs(gesture) do
      ms = ms - beats(hold, factor) * M.beat
      if ms < 0 then
        return hold[1], true
      end
    end
  end
  return "neutral", false
end

--- Lists consecutive holds for frame inspection and package exports.
---@param face string
---@param motion? table
---@param interval? number milliseconds per beat
---@return table[]
function M.timeline(face, motion, interval)
  local holds = {}
  local elapsed = 0
  while true do
    local pose, playing = M.pose(elapsed, face, motion)
    if not playing then
      return holds
    end
    local last = holds[#holds]
    if last and last.pose == pose then
      last.ms = last.ms + (interval or M.beat)
    else
      table.insert(holds, { pose = pose, ms = interval or M.beat })
    end
    elapsed = elapsed + M.beat
  end
end

return M
