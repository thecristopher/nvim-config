-- Easing curves and color interpolation shared by every Yggdrasil animation.
-- Colors here are the 24 bit integers nvim_get_hl hands back, not hex strings.
local M = {}

M.easings = {
  linear = function(t)
    return t
  end,
  out_cubic = function(t)
    return 1 - (1 - t) ^ 3
  end,
  in_cubic = function(t)
    return t ^ 3
  end,
  in_out_sine = function(t)
    return -(math.cos(math.pi * t) - 1) / 2
  end,
  out_expo = function(t)
    return t >= 1 and 1 or 1 - 2 ^ (-10 * t)
  end,
}

-- the shared lengths, so a fade in one module feels like a fade in any other
M.DURATIONS = {
  -- a group settling after a flash: a mode change, a selection, a lock on
  quick = 220,
  -- something rising into place: the HUD's entrance, a parry
  settle = 320,
}

-- the pace never slows an animation down: modules close their floats on their own timers, so a
-- longer tween would be cut short
M.PACE_MIN, M.PACE_MAX = 0.25, 1

--- A tween's length at the pace chosen in vim.g.yggdrasil_motion_pace, 1 when none is set.
---@param duration integer ms
---@param pace number|nil 0.25 to 1, lower is quicker
---@return integer
function M.paced(duration, pace)
  if type(pace) ~= "number" then
    return duration
  end
  local clamped = math.max(M.PACE_MIN, math.min(M.PACE_MAX, pace))
  return math.floor(duration * clamped + 0.5)
end

--- How far a tween has come after one more tick. A steady one never counts more than `max_step`
--- per tick, so a busy editor pauses it instead of making it skip ahead.
---@param elapsed integer ms counted so far
---@param since integer ms since the last tick
---@param max_step integer|nil nil follows the clock whatever it skips
---@return integer
function M.advance(elapsed, since, max_step)
  return elapsed + (max_step and math.min(since, max_step) or since)
end

function M.ease(name, t)
  return (M.easings[name] or M.easings.linear)(M.progress(t, 1))
end

-- how far through an animation we are, clamped so late timer ticks never overshoot
function M.progress(elapsed, duration)
  if duration <= 0 then
    return 1
  end
  return math.max(0, math.min(1, elapsed / duration))
end

function M.mix(from, to, t)
  local function channel(color, shift)
    return math.floor(color / 2 ^ shift) % 256
  end
  local function lerp(shift)
    return math.floor(channel(from, shift) + (channel(to, shift) - channel(from, shift)) * t + 0.5)
  end
  return lerp(16) * 65536 + lerp(8) * 256 + lerp(0)
end

local COLOR_KEYS = { "fg", "bg", "sp" }

-- a highlight group partway between two snapshots; everything but colors snaps to the target
function M.mix_hl(from, to, t)
  local attrs = vim.deepcopy(to)
  if not from or from.link or to.link then
    return attrs
  end
  for _, key in ipairs(COLOR_KEYS) do
    if from[key] and to[key] then
      attrs[key] = M.mix(from[key], to[key], t)
    end
  end
  return attrs
end

-- only groups whose colors actually move are worth repainting every frame
function M.changed_groups(before, after)
  local names = {}
  for name, to in pairs(after) do
    local from = before[name]
    if from and not from.link and not to.link then
      for _, key in ipairs(COLOR_KEYS) do
        if from[key] and to[key] and from[key] ~= to[key] then
          table.insert(names, name)
          break
        end
      end
    end
  end
  table.sort(names)
  return names
end

--- The next beat of a rhythm after now, counted from the clock's epoch so every rhythm that
--- shares a period, or a multiple of one, lands on the same frame.
---@param now integer milliseconds
---@param epoch integer milliseconds when the clock started counting
---@param interval integer milliseconds between beats
---@return integer milliseconds
function M.next_beat(now, epoch, interval)
  local step = math.max(1, interval)
  local beats = math.floor((now - epoch) / step) + 1
  return epoch + beats * step
end

--- How long the clock can sleep before the earliest subscriber is due.
---@param dues integer[] absolute milliseconds when each subscriber wants its next frame
---@param now integer milliseconds
---@return integer|nil milliseconds (nil when nobody is waiting)
function M.sleep_for(dues, now)
  local earliest
  for _, due in ipairs(dues) do
    earliest = earliest and math.min(earliest, due) or due
  end
  if not earliest then
    return nil
  end
  return math.max(0, earliest - now)
end

--- Tells whether a subscriber ticks now: tweens always finish, ambient loops sleep while motion is
--- off, and also out of focus unless they are meant to be watched from another app.
---@param sub { ambient?: boolean, unfocused?: boolean }
---@param focused boolean whether the terminal has the focus
---@param enabled boolean whether motion is on
---@return boolean
function M.awake(sub, focused, enabled)
  if not sub.ambient then
    return true
  end
  return enabled and (focused or sub.unfocused == true)
end

function M.to_int(hex)
  return tonumber(hex:sub(2), 16)
end

function M.to_hex(color)
  return ("#%06X"):format(color)
end

return M
