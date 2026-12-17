-- The camera's light meter in the statusline: a needle over an exposure scale, steady on zero while
-- the buffer is clean, swaying a stop over as warnings come in and pinned blinking at the top of
-- the scale, overexposed, once there are errors. Pure logic only, times are milliseconds.
local ecg = require("yggdrasil.ecg.actions")

local M = {}

-- the scale runs from -STOPS to +STOPS with zero, the right exposure, in the middle
M.STOPS = 3

-- where the needle rests for each condition the ECG reads, how far it sways like an analog needle
-- that never quite settles, and how fast it blinks when the shot is blown
M.READINGS = {
  fine = { stop = 0, sway = 0.2, period = 2400 },
  caution = { stop = 1, sway = 0.7, period = 1600 },
  danger = { stop = M.STOPS, sway = 0, period = 1, blink = 450 },
}

M.GLYPHS = { under = "-", over = "+", tick = "·", zero = "│", needle = "◆" }

-- how long the signature's kiss stays beside the meter after a save
M.KISS_MS = 2400

--- Reads the exposure from the buffer's diagnostics, the same way the ECG does.
---@param errors integer
---@param warnings integer
---@return string condition: fine, caution or danger
function M.condition(errors, warnings)
  return ecg.condition(errors, warnings)
end

--- Returns the stop the needle points at in a moment.
---@param elapsed number milliseconds since the meter started
---@param condition string from M.condition
---@return integer from -STOPS to STOPS
function M.needle(elapsed, condition)
  local reading = M.READINGS[condition]
  local sway = reading.sway * math.sin(2 * math.pi * elapsed / reading.period)
  local stop = math.floor(reading.stop + sway + 0.5)
  return math.max(-M.STOPS, math.min(M.STOPS, stop))
end

--- Tells whether the needle shows in a moment: it blinks like a viewfinder warning when blown.
---@param elapsed number milliseconds since the meter started
---@param condition string from M.condition
---@return boolean
function M.lit(elapsed, condition)
  local blink = M.READINGS[condition].blink
  if not blink then
    return true
  end
  return math.floor(elapsed / blink) % 2 == 0
end

--- Returns the scale as pieces of `{ text, part }`, part being "end", "tick", "zero" or "needle".
---@param needle integer from M.needle
---@param lit boolean from M.lit
---@return { [1]: string, [2]: string }[]
function M.scale(needle, lit)
  local pieces = { { M.GLYPHS.under, "end" } }
  for stop = -M.STOPS, M.STOPS do
    if lit and stop == needle then
      table.insert(pieces, { M.GLYPHS.needle, "needle" })
    elseif stop == 0 then
      table.insert(pieces, { M.GLYPHS.zero, "zero" })
    else
      table.insert(pieces, { M.GLYPHS.tick, "tick" })
    end
  end
  table.insert(pieces, { M.GLYPHS.over, "end" })
  return pieces
end

--- Tells whether the kiss of the last save still shows.
---@param now number milliseconds
---@param saved_at number|nil when the last save happened, nil before any
---@return boolean
function M.kissed(now, saved_at)
  return saved_at ~= nil and now - saved_at < M.KISS_MS
end

return M
