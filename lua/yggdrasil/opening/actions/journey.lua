-- The journey of the week: the World Tree rises, you choose one of the worlds that hang from it, the
-- thread climbs there and the view dives in. Pure logic only, times are milliseconds.
local opening = require("yggdrasil.opening.actions")
local ease = require("yggdrasil.motion.actions")

local M = {}

M.CLIMB = 1500
M.DIVE = 1500

-- the tree is whole and named, so there is something to choose from
local RISEN = opening.TIMES.words.to
local GAP = 5
local HINT = "← → choose   ·   enter travel   ·   esc stay on course"

---@class OpeningWorld
---@field region string
---@field title string
---@field order integer where it hangs on the tree
---@field color string "#RRGGBB"

---@class OpeningJourney
---@field worlds OpeningWorld[]
---@field at integer the world under the cursor
---@field home integer the world this week travels to when nobody chooses
---@field phase "rise"|"choose"|"travel"|"arrived"
---@field skipped integer milliseconds a key jumped over
---@field since? integer when the travel began
---@field chosen? boolean whether the world was picked by hand
---@field landed? boolean whether the last frame of the dive is on screen

--- Starts a journey with the cursor on the world you are in.
---@param worlds OpeningWorld[]
---@param region string name of the region in use
---@return OpeningJourney
function M.begin(worlds, region)
  local home = 1
  for index, world in ipairs(worlds) do
    if world.region == region then
      home = index
    end
  end
  return { worlds = worlds, at = home, home = home, phase = "rise", skipped = 0 }
end

---@param trip OpeningJourney
---@return OpeningWorld
function M.world(trip)
  return trip.worlds[trip.at]
end

--- The time of the tree, ahead of the real one when a key skipped its growth.
---@param trip OpeningJourney
---@param elapsed number
---@return number
function M.clock(trip, elapsed)
  return elapsed + trip.skipped
end

-- how far the thread has climbed and the view has dived, from 0 to 1
local function progress(trip, elapsed)
  if not trip.since then
    return 0, 0
  end
  local into = elapsed - trip.since
  return ease.progress(math.max(0, into), M.CLIMB),
    ease.progress(math.max(0, into - M.CLIMB), M.DIVE)
end

--- Moves the journey to the phase this moment belongs to.
---@param trip OpeningJourney
---@param elapsed number
function M.advance(trip, elapsed)
  if trip.phase == "rise" and M.clock(trip, elapsed) >= RISEN then
    trip.phase = "choose"
  elseif trip.phase == "travel" then
    local _, dived = progress(trip, elapsed)
    if trip.landed then
      trip.phase = "arrived"
    end
    trip.landed = dived >= 1
  end
end

local function depart(trip, elapsed)
  trip.phase, trip.since = "travel", elapsed
end

local function step(by)
  return function(trip)
    trip.at = (trip.at - 1 + by) % #trip.worlds + 1
  end
end

local function choose(trip, elapsed)
  trip.chosen = true
  depart(trip, elapsed)
end

local function stay(trip, elapsed)
  trip.at = trip.home
  depart(trip, elapsed)
end

local CHOICES = {
  h = step(-1),
  k = step(-1),
  ["<Left>"] = step(-1),
  ["<Up>"] = step(-1),
  ["<S-Tab>"] = step(-1),
  l = step(1),
  j = step(1),
  ["<Right>"] = step(1),
  ["<Down>"] = step(1),
  ["<Tab>"] = step(1),
  ["<CR>"] = choose,
  ["<Space>"] = choose,
  ["<Esc>"] = stay,
  ["<C-C>"] = stay,
  q = stay,
}

--- What a key does: it skips the growth and the travel, and walks the worlds in between.
---@param trip OpeningJourney
---@param key string as keytrans() writes it
---@param elapsed number
function M.press(trip, key, elapsed)
  if trip.phase == "rise" then
    trip.skipped = math.max(0, RISEN - elapsed)
    trip.phase = "choose"
  elseif trip.phase == "travel" then
    trip.phase = "arrived"
  elseif trip.phase == "choose" and CHOICES[key] then
    CHOICES[key](trip, elapsed)
  end
end

--- The beats the journey holds itself: the thread waits for a choice and the tree never leaves.
---@param trip OpeningJourney
---@param elapsed number
---@return table<string, number>
function M.held(trip, elapsed)
  local climbed = progress(trip, elapsed)
  local held = { thread = ease.ease("in_out_sine", climbed), leave = 0 }
  if trip.since then
    held.name = 1 - climbed
  end
  return held
end

--- How far the view has dived into the world, nil until the thread gets there.
---@param trip OpeningJourney
---@param elapsed number
---@return number|nil from 0 to 1
function M.dived(trip, elapsed)
  local _, dived = progress(trip, elapsed)
  return dived > 0 and dived or nil
end

-- every title in a row, or only the one under the cursor when they do not fit
local function titles(trip, columns)
  local shown, wide = {}, -GAP
  for index, world in ipairs(trip.worlds) do
    local here = index == trip.at
    local text = (here and "‹ %s ›" or "  %s  "):format(world.title)
    shown[index] = { text = text, here = here, world = world }
    wide = wide + vim.fn.strdisplaywidth(text) + GAP
  end
  if wide <= columns - 4 then
    return shown, wide
  end
  local only = shown[trip.at]
  return { only }, vim.fn.strdisplaywidth(only.text)
end

--- The worlds to choose from under the name, and the keys that do it.
---@param trip OpeningJourney
---@param elapsed number
---@param page { columns: integer, lines: integer, words_row: integer }
---@param tones { text: string, hint: string }
---@return table[] words for the tree
function M.words(trip, elapsed, page, tones)
  local climbed = progress(trip, elapsed)
  local alpha = opening.beat("words", M.clock(trip, elapsed)) * (1 - climbed)
  if alpha == 0 then
    return {}
  end
  local shown, wide = titles(trip, page.columns)
  local words, col = {}, math.floor((page.columns - wide) / 2)
  for _, title in ipairs(shown) do
    words[#words + 1] = {
      row = page.words_row,
      col = col,
      text = title.text,
      fg = title.here and title.world.color or tones.text,
      alpha = alpha * (title.here and 1 or 0.55),
    }
    col = col + vim.fn.strdisplaywidth(title.text) + GAP
  end
  words[#words + 1] = { row = page.lines - 1, text = HINT, fg = tones.hint, alpha = alpha * 0.8 }
  return words
end

return M
