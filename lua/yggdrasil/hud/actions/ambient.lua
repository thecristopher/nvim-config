-- Each world's own life on top of the HUD's modern surface, drawn by changing a few highlight
-- groups per frame instead of the buffer: the light of grace flowing out along the Roundtable's
-- rules, the CRT of the Resident Evil case (scanlines, a refresh bar rolling down the screen and a
-- lamp that fails now and then) and the marquee bulbs chasing around the dressing room's sign.
-- Pure: time in, looks and rows out.
local surface = require("yggdrasil.hud.actions.surface")

local M = {}

-- Light reaches the central letter first and travels out to both wings.
function M.marquee(progress, distance)
  local t = math.max(0, math.min(1, (progress - distance * 0.12) / 0.52))
  return 1 - (1 - t) ^ 3
end

-- how often the ambient frame is drawn
M.FRAME_MS = 60
-- the HUD's entrance owns the colors until it settles
M.SETTLE_MS = 480

-- the light of grace: one pulse runs out from the title along every rule, then rests
M.GRACE = { period = 3200, travel = 1800, width = 1.3, boost = 0.4 }
-- the CRT's refresh bar takes this long from the top of the screen to the bottom, then waits
M.ROLL = { period = 7000, travel = 2600 }
-- the lamp over the banner fails for these moments of every cycle, in ms from its start
M.LAMP = { period = 9000, dark = { { 4200, 4260 }, { 4340, 4380 }, { 4520, 4640 } } }
-- the marquee's bulbs light one phase out of three at a time
M.BULB_PHASES = 3
M.BULB_STEP_MS = 180
M.BULB = "●"

--- How much brighter each shade of a fading rule burns at this moment of the grace's pulse.
---@param elapsed integer ms since the ambient began
---@return number[] boost per shade, 1 is the shade by the title
function M.grace_boost(elapsed)
  local g = M.GRACE
  local into = elapsed % g.period
  local boosts = {}
  -- the pulse starts just before the first shade and leaves just past the last one
  local position = into <= g.travel and (into / g.travel) * (surface.FADE_STEPS + 2) - 0.5 or nil
  for step = 1, surface.FADE_STEPS do
    local lift = 0
    if position then
      lift = math.max(0, 1 - math.abs(step - position) / g.width) * g.boost
    end
    boosts[step] = lift
  end
  return boosts
end

--- The looks of the fading rules at this moment of the grace's pulse.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param elapsed integer
---@return table<string, table>
function M.grace_looks(p, blend, elapsed)
  local looks = {}
  for step, boost in ipairs(M.grace_boost(elapsed)) do
    local alpha = math.min(1, surface.FADE_ALPHA[step] + boost)
    local gold = blend(p.yellow, p.base, alpha)
    -- the crest of the pulse runs paler, like light and not only more gold
    looks[surface.fade_group(step)] = { fg = boost > 0.2 and blend(p.text, gold, boost) or gold }
  end
  return looks
end

--- The screen row the CRT's refresh bar crosses at this moment, nil while it waits.
---@param elapsed integer
---@param height integer rows of the window
---@return integer|nil zero based row
function M.roll_row(elapsed, height)
  local into = elapsed % M.ROLL.period
  if into >= M.ROLL.travel or height <= 0 then
    return nil
  end
  return math.floor(into / M.ROLL.travel * height)
end

--- Tells whether a row carries a scanline: every other one, like the old monitors.
---@param row integer zero based
---@return boolean
function M.scanline(row)
  return row % 2 == 1
end

--- Tells whether the lamp over the banner is failing at this moment.
---@param elapsed integer
---@return boolean
function M.lamp_dark(elapsed)
  local into = elapsed % M.LAMP.period
  for _, moment in ipairs(M.LAMP.dark) do
    if into >= moment[1] and into < moment[2] then
      return true
    end
  end
  return false
end

--- The group of one bulb of the marquee, so neighbors take turns lighting up.
---@param index integer the bulb's place around the sign, from 1
---@return string
function M.bulb_group(index)
  return "YggHudBulb" .. ((index - 1) % M.BULB_PHASES + 1)
end

--- The phase of bulbs lit at this moment.
---@param elapsed integer
---@return integer from 1 to BULB_PHASES
function M.bulb_phase(elapsed)
  return math.floor(elapsed / M.BULB_STEP_MS) % M.BULB_PHASES + 1
end

--- The looks of the marquee's bulbs at this moment: one phase lit, the others glowing low.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param elapsed integer
---@return table<string, table>
function M.bulb_looks(p, blend, elapsed)
  local lit = M.bulb_phase(elapsed)
  local looks = {}
  for phase = 1, M.BULB_PHASES do
    looks["YggHudBulb" .. phase] = phase == lit
        and { fg = blend(p.yellow, "#FFFFFF", 0.7), bold = true }
      or { fg = blend(p.yellow, p.base, 0.35) }
  end
  return looks
end

--- The groups the CRT and the marquee paint with at rest.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@return table<string, table>
function M.groups(p, blend)
  local groups = M.bulb_looks(p, blend, 0)
  groups.YggHudScan = { bg = blend(p.crust, p.base, 0.55) }
  groups.YggHudRoll = { bg = surface.tones(p, blend).ghost }
  groups.YggHudLamp = { fg = p.yellow, bold = true }
  return groups
end

--- The lamp over the banner, lit or failing.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param dark boolean
---@return table
function M.lamp_look(p, blend, dark)
  if dark then
    return { fg = blend(p.yellow, p.base, 0.25), bold = true }
  end
  return { fg = p.yellow, bold = true }
end

return M
