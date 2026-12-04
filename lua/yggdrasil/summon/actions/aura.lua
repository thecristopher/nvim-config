-- The aura around Claude's panel: the color its border and crown wear for what Claude is doing,
-- in the franchise's own way. The Lands Between breathe in the region's accent, Raccoon City reads
-- the ECG (Fine, Caution, Danger) and the stage lights warm up, with the red tally while it rolls.
-- Pure logic only, yggdrasil/summon/aura.lua paints it on yggdrasil/motion's clock.
local blend = require("yggdrasil.themes.actions").blend

local M = {}

-- how long one breath, one ECG blink and one light pulse take
M.BREATH_MS = 2400
M.BLINK_MS = 700
M.PULSE_MS = 1100

-- palette slots per phase: the color it settles on and, for the ones that move, where it moves from
local LOOKS = {
  breath = {
    idle = { to = "overlay0" },
    thinking = { from = "overlay0", to = "yellow", wave = "breath" },
    editing = { to = "yellow" },
    running = { to = "maroon" },
    waiting = { from = "surface2", to = "peach", wave = "pulse" },
    compacting = { from = "overlay0", to = "sky", wave = "breath" },
  },
  ecg = {
    idle = { to = "overlay0" },
    thinking = { to = "green" },
    editing = { to = "peach" },
    running = { to = "red" },
    waiting = { from = "surface1", to = "red", wave = "blink" },
    compacting = { from = "overlay0", to = "teal", wave = "breath" },
  },
  stage_lights = {
    idle = { to = "surface2" },
    thinking = { from = "peach", to = "yellow", wave = "breath" },
    editing = { to = "yellow" },
    running = { to = "red" },
    waiting = { from = "surface2", to = "pink", wave = "pulse" },
    compacting = { from = "overlay0", to = "lavender", wave = "breath" },
  },
}

--- A smooth breath, 0 at rest and 1 at its fullest.
---@param elapsed integer ms
---@param period integer ms
---@return number
function M.breath(elapsed, period)
  return (1 - math.cos(2 * math.pi * (elapsed % period) / period)) / 2
end

--- A hard blink like the ECG's warning light, on for the first half.
---@param elapsed integer ms
---@param period integer ms
---@return number 0 or 1
function M.blink(elapsed, period)
  return (elapsed % period) < period / 2 and 1 or 0
end

local function amount(wave, elapsed)
  if wave == "breath" then
    return M.breath(elapsed, M.BREATH_MS)
  end
  if wave == "blink" then
    return M.blink(elapsed, M.BLINK_MS)
  end
  return M.breath(elapsed, M.PULSE_MS)
end

--- Whether a phase keeps moving, so the clock has to keep painting it.
---@param mechanic string
---@param phase string
---@return boolean
function M.moves(mechanic, phase)
  local look = (LOOKS[mechanic] or LOOKS.breath)[phase]
  return look ~= nil and look.wave ~= nil
end

--- The color the aura wears right now.
---@param mechanic string "breath", "ecg" or "stage_lights"
---@param phase string from yggdrasil.summon.actions PHASES
---@param palette table<string, string> the region's palette
---@param elapsed integer|nil ms since the phase began, nil when motion is stilled
---@return string hex
function M.color(mechanic, phase, palette, elapsed)
  local look = (LOOKS[mechanic] or LOOKS.breath)[phase] or { to = "overlay0" }
  local to = palette[look.to] or palette.text
  if not look.wave or not elapsed then
    return to
  end
  local from = palette[look.from] or palette.overlay0
  return blend(to, from, amount(look.wave, elapsed))
end

--- Whether the tally light shows in the crown: only the stage lights have one, red while rolling.
---@param mechanic string
---@param phase string
---@return boolean
function M.tally(mechanic, phase)
  return mechanic == "stage_lights" and phase == "running"
end

return M
