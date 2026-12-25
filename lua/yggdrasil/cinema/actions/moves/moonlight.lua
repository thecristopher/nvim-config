-- The last spear turns the boss and the page to silver ash.
local aim = require("yggdrasil.cinema.actions.aim")
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")
local kit = require("yggdrasil.opening.actions.kit")

local fire = { column = 0, name = "Ignis", color = 0xff802f }
local flame = { column = 1, name = "Sacred Flame", color = 0xffdf75 }
local bolt = { column = 2, name = "Guiding Bolt", color = 0x87eaff }

local M = {
  light = "yellow",
  clash = "images/cinema/shadowheart",
  cracks = true,
  flash = { kick = 0.9, shatter = 0.25 },
  dusk = 0.35,
  spots = {
    { spell = fire, x = -14, y = 42, side = -1 },
    { spell = flame, x = 15, y = 50, side = 1 },
    { spell = bolt, x = 2, y = 36, side = 1 },
    { spell = fire, x = -10, y = 60, side = -1 },
    { spell = flame, x = 10, y = 62, side = 1 },
    { spell = bolt, x = -4, y = 50, side = -1 },
  },
}

-- screens the wave crosses in a second, and what a cell of ash lives
local WAVE, ASH = 1.15, 0.75

-- the moon stands over the spot it is about to strike
function M.arm(scene, blow)
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  if blow.spell == flame then
    return x, scene.lines * 0.15
  end
  if blow.spell == fire then
    local side = blow.side * scene.columns * 0.37
    return math.max(4, math.min(scene.columns - 4, x + side)), y + scene.lines * 0.24
  end
  return x + blow.side * scene.lines * 0.7, scene.lines * 0.3
end

-- it waxes: a crescent that closes into a full moon
function M.charge(layer, scene, blow, full, elapsed)
  if scene.layers and scene.layers.ids.spells and elapsed >= blow.at - 260 then
    return
  end
  local x, y = M.arm(scene, blow)
  local radius = scene.lines * 0.32 * blow.size
  if blow.spell == fire then
    aim.disc(layer, x, y, radius * full * 0.62, 1)
    aim.sparks(layer, x, y, radius * full, scene.lines * 0.6, full, elapsed)
    return
  end
  local dark = radius * 2.1 * full
  for dy = -math.ceil(radius), math.ceil(radius) do
    for dx = -math.ceil(radius), math.ceil(radius) do
      local lit = dx * dx + dy * dy <= radius * radius
      local shaded = (dx - dark) ^ 2 + dy * dy <= radius * radius
      if lit and not shaded then
        canvas.dot(layer, x * 2 + dx, y * 2 + dy, 0.55 + 0.45 * full)
      end
    end
  end
  aim.sparks(layer, x, y, radius, scene.lines * 0.9 * blow.size, full, elapsed)
end

-- a spear of light from one point to another, sharp at its head
local function spear(layer, from, to, thick, shade)
  local steps = 14
  for step = 1, steps do
    local a, b = (step - 1) / steps, step / steps
    canvas.line(
      layer,
      { from[1] + (to[1] - from[1]) * a, from[2] + (to[2] - from[2]) * a },
      { from[1] + (to[1] - from[1]) * b, from[2] + (to[2] - from[2]) * b },
      math.max(0.5, thick * math.sin(math.min(1, b * 1.15) * math.pi) ^ 0.6),
      shade * (0.4 + 0.6 * b)
    )
  end
end

function M.blow(layer, scene, blow, age)
  if scene.layers and scene.layers.ids.spells then
    return aim.burst(layer, scene, blow, age)
  end
  if age < -aim.SWING or age >= aim.BURST then
    return
  end
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  local ax, ay = M.arm(scene, blow)
  local fallen = math.min(1, 1 + age / aim.SWING)
  local tail = math.max(0, fallen - 0.6) + math.max(0, age) / aim.BURST * 0.6
  local fade = 1 - math.max(0, age) / aim.BURST
  local function on_way(share)
    return { (ax + (x - ax) * share) * 2, (ay + (y - ay) * share) * 2 }
  end
  if blow.spell == fire and age < 0 then
    local head = on_way(fallen)
    aim.disc(layer, head[1] / 2, head[2] / 2, scene.lines * 0.09 * blow.size, 1)
  elseif blow.spell == flame then
    for side = -1, 1, 2 do
      local start = on_way(tail)
      start[1] = start[1] + side * scene.lines * 0.19 * fade
      spear(layer, start, on_way(fallen), 2 * blow.size, fade)
    end
  end
  if tail < fallen then
    spear(layer, on_way(tail), on_way(fallen), 3.2 * blow.size, fade)
  end
  aim.burst(layer, scene, blow, age)
end

-- the crescent each spear leaves burned in the glass
function M.scar(layer, _, mark)
  if mark.last then
    return
  end
  local radius = mark.reach * 0.3
  for step = 0, 40 do
    local along = step / 40
    local angle = math.pi * (0.35 + 1.3 * along)
    local thick = 2.2 * math.sin(along * math.pi)
    local at = { mark.x * 2 + math.cos(angle) * radius, mark.y * 2 + math.sin(angle) * radius }
    canvas.line(layer, at, at, thick, 1)
  end
end

-- the last spear, from the top of the sky to the floor, and the pillar it leaves standing
function M.final(layer, scene, age, swing)
  if age < -swing or age > 620 then
    return
  end
  local x = scene.heart.x * 2
  local floor = scene.lines * 4
  if age < 0 then
    local head = floor * ease.ease("in_cubic", 1 + age / swing)
    spear(layer, { x, head - floor * 0.7 }, { x, head }, scene.lines * 0.12, 1)
    return
  end
  local left = 1 - ease.ease("in_cubic", age / 620)
  local wide = scene.lines * 0.3 * left
  for dx = -math.floor(wide), math.floor(wide) do
    canvas.line(
      layer,
      { x + dx, 0 },
      { x + dx, floor },
      0.5,
      left * (1 - math.abs(dx) / (wide + 1))
    )
  end
end

--- Time since the silver wave reached a point in columns and doubled rows.
---@param scene BattleScene
---@param x number
---@param y number
---@param seconds number
---@return number, number, number, number, number
function M.wave(scene, x, y, seconds)
  local dx, dy = x - scene.heart.x, y - scene.heart.y
  local far = math.max(1, math.sqrt(dx * dx + dy * dy))
  local loose = kit.noise(math.floor(x), math.floor(y / 2))
  return seconds - far / (scene.columns * WAVE) - loose * 0.12, dx, dy, far, loose
end

-- the wave rolls out from the spear, and what it passes lets go and rises as ash
function M.scatter(scene, cells, seconds, left)
  local out = {}
  for cell = 0, scene.columns * scene.lines - 1 do
    local held = cells[cell]
    if held and held[1] ~= " " then
      local column, line = cell % scene.columns, math.floor(cell / scene.columns)
      local age, dx, dy, far, loose = M.wave(scene, column, line * 2, seconds)
      if age < 0 then
        out[cell] = held
      elseif age < ASH then
        local share = age / ASH
        local x = column + dx / far * share * 13 + (loose - 0.5) * share * 9
        local y = line + dy / far * share * 3 - share * share * scene.lines * (0.1 + 0.22 * loose)
        local at_column, at_line = math.floor(x + 0.5), math.floor(y + 0.5)
        if
          at_column >= 0
          and at_column < scene.columns
          and at_line >= 0
          and at_line < scene.lines
        then
          local glyph = share < 0.12 and held[1] or share < 0.5 and "∙" or "·"
          out[at_line * scene.columns + at_column] =
            { glyph, "light", (0.45 + 0.55 * loose) * (1 - share) * math.max(0.3, left) }
        end
      end
    end
  end
  return out
end

-- a full moon where the boss stood, its light resting on the floor
function M.backlight(scene, power, elapsed)
  local radius = scene.lines * 0.62
  local breath = 1 + 0.04 * math.sin(elapsed / 420)
  return function(column, line)
    local dx, dy = column - scene.heart.x, line * 2 - scene.lines
    local far = math.sqrt(dx * dx + dy * dy) / (radius * breath)
    if far < 1 then
      local sea = math.sin(dx * 0.23 + 1.3) * math.sin(dy * 0.19 + dx * 0.07)
      return power * (0.62 + (sea > 0.35 and -0.13 or 0))
    end
    return power * 0.5 * math.exp(-(far - 1) * 1.5)
  end
end

return M
