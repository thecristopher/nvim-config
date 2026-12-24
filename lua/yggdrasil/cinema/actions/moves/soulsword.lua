-- Magik, with the Soulsword: every slash leaves its cut open on the screen, and the last one goes
-- corner to corner. Nothing happens for a breath, and then the two halves slide apart with Limbo
-- burning between them.
local aim = require("yggdrasil.cinema.actions.aim")
local canvas = require("yggdrasil.opening.actions.canvas")
local rift = require("yggdrasil.cinema.actions.rift")

-- the last cut climbs to the right, in radians
local CUT = -0.52

local M = {
  light = "yellow",
  behind = "red",
  cracks = false,
  cut = CUT,
  clash = "images/cinema/clash",
  flash = { kick = 0.3, shatter = 0.3 },
  spots = {
    { technique = "Soulsword", x = -8, y = 44, side = -1, angle = -0.75 },
    { technique = "Stepping Discs", x = 8, y = 48, side = 1, angle = 0.62 },
    { technique = "Umbral Incursion", x = 0, y = 58, side = -1, angle = -0.2 },
    { technique = "Eldritch Whirl", x = 10, y = 38, side = 1, angle = 1.15 },
    { technique = "Stepping Discs", x = -10, y = 52, side = -1, angle = -1.1 },
    { technique = "Soulsword", x = 2, y = 36, side = 1, angle = 0.25 },
  },
}

-- she stands at the end of the cut she is about to make
function M.arm(scene, blow)
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  local reach = scene.lines * 1.15
  local row = y + blow.side * math.sin(blow.angle) * reach
  return x + blow.side * math.abs(math.cos(blow.angle) * 0.5 + 0.6) * reach,
    math.max(scene.lines * 0.5, math.min(scene.lines * 1.4, row))
end

-- a blade, wide at its middle and sharp at both ends
local function blade(layer, x, y, angle, long, thick, shade)
  local cos, sin = math.cos(angle), math.sin(angle)
  local steps = 22
  for step = 1, steps do
    local a, b = (step - 1) / steps * 2 - 1, step / steps * 2 - 1
    canvas.line(
      layer,
      { x * 2 + cos * long * a, y * 2 + sin * long * a },
      { x * 2 + cos * long * b, y * 2 + sin * long * b },
      math.max(0.5, thick * (1 - ((a + b) / 2) ^ 2)),
      shade
    )
  end
end

-- the sword grows out of her hand with every line
function M.charge(layer, scene, blow, full, elapsed)
  local x, y = M.arm(scene, blow)
  local long = scene.lines * 0.75 * (0.75 + 0.25 * blow.size) * full
  local shiver = full > 0.9 and 0.02 * math.sin(elapsed / 11) or 0
  local lean = -math.pi / 2 + blow.side * 0.35 + shiver
  local cos, sin = math.cos(lean), math.sin(lean)
  -- the guard and the grip stay in place, the blade climbs from them
  local grip = { x * 2 - cos * scene.lines * 0.2, y * 2 - sin * scene.lines * 0.2 }
  canvas.line(layer, grip, { x * 2, y * 2 }, 1.5, full)
  local guard = scene.lines * 0.16
  canvas.line(
    layer,
    { x * 2 - sin * guard, y * 2 + cos * guard },
    { x * 2 + sin * guard, y * 2 - cos * guard },
    1.5,
    full
  )
  local tip = { x * 2 + cos * long * 2, y * 2 + sin * long * 2 }
  for step = 1, 12 do
    local a, b = (step - 1) / 12, step / 12
    canvas.line(
      layer,
      { x * 2 + (tip[1] - x * 2) * a, y * 2 + (tip[2] - y * 2) * a },
      { x * 2 + (tip[1] - x * 2) * b, y * 2 + (tip[2] - y * 2) * b },
      math.max(0.5, 2.8 * blow.size * (1 - b * b)),
      0.6 + 0.4 * full
    )
  end
  aim.sparks(layer, x, y, 3, scene.lines * 0.9 * blow.size, full, elapsed)
end

local function arc(layer, x, y, rx, ry, phase, sweep, shade)
  local previous
  for i = 0, 36 do
    local angle = phase + sweep * i / 36
    local point = { x * 2 + rx * math.cos(angle), y * 2 + ry * math.sin(angle) }
    if previous then
      canvas.line(layer, previous, point, 0.6 + 1.7 * i / 36, shade)
    end
    previous = point
  end
end

local function flourish(layer, scene, blow, x, y, age)
  local reach = scene.lines * 0.72
  local t = (age + aim.SWING) / (aim.SWING + aim.BURST)
  local power = math.sin(t * math.pi)
  if blow.technique == "Stepping Discs" then
    for side = -1, 1, 2 do
      local cx = x + side * reach * math.cos(blow.angle)
      local cy = y + side * reach * math.sin(blow.angle)
      arc(layer, cx, cy, reach * 0.22, reach * 0.68, side * t * 7, 2 * math.pi, power)
    end
  elseif blow.technique == "Eldritch Whirl" then
    arc(layer, x, y, reach * 1.7, reach * 0.82, t * 8, math.pi * 1.7, power)
  elseif blow.technique == "Umbral Incursion" then
    for side = -1, 1, 2 do
      blade(layer, x, y + side * 4 * power, blow.angle, reach * 2, 1.5, power)
    end
  end
end

function M.blow(layer, scene, blow, age)
  if age < -aim.SWING or age >= aim.BURST then
    return
  end
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  flourish(layer, scene, blow, x, y, age)
  local long = scene.lines * 1.9 * (0.6 + 0.4 * blow.size)
  if age < 0 then
    local run = 1 + age / aim.SWING
    local middle = blow.side * (1 - run) * long / 2
    blade(
      layer,
      x + math.cos(blow.angle) * middle,
      y + math.sin(blow.angle) * middle,
      blow.angle,
      long * run,
      3.5 * blow.size,
      1
    )
    return
  end
  local left = 1 - age / aim.BURST
  blade(layer, x, y, blow.angle, long, 4.5 * blow.size * left, 0.4 + 0.6 * left)
end

-- a cut stays open, thin and straight
function M.scar(layer, scene, mark)
  local long = mark.last and scene.columns * 2.4 or mark.reach * 2.2
  blade(layer, mark.x, mark.y, mark.angle, long, mark.last and 1.4 or 1.2, 1)
end

function M.final(layer, scene, age, swing)
  if age < -swing or age > 160 then
    return
  end
  local long = scene.columns * 1.3
  if age < 0 then
    local run = 1 + age / swing
    local middle = (run - 1) * long / 2
    local x, y = scene.heart.x + math.cos(CUT) * middle, scene.heart.y + math.sin(CUT) * middle
    blade(layer, x, y, CUT, long * run, 5, 1)
    return
  end
  blade(layer, scene.heart.x, scene.heart.y, CUT, long * 2, 9 * (1 - age / 160), 1)
end

-- two halves, each sliding its own way along the cut and away from it
function M.scatter(scene, cells, seconds, left)
  local dx, dy = rift.slide(scene, seconds)
  local cos, sin = math.cos(CUT), math.sin(CUT)
  local out = {}
  for cell = 0, scene.columns * scene.lines - 1 do
    local column, line = cell % scene.columns, math.floor(cell / scene.columns)
    local over = (column - scene.heart.x) * sin - (line * 2 - scene.heart.y) * cos > 0
    local way = over and 1 or -1
    local at_column, at_line = column + way * dx, line + way * dy
    if at_column >= 0 and at_column < scene.columns and at_line >= 0 and at_line < scene.lines then
      local held = cells[cell]
      out[at_line * scene.columns + at_column] = held
          and { held[1], held[2], held[3] * (0.4 + 0.6 * left), true }
        or { " ", "page", 0, true }
    end
  end
  return out
end

-- Limbo: tongues of fire climbing from the floor
function M.backlight(scene, power, elapsed)
  local tall = scene.lines
  return function(column, line)
    local up = (tall - line) / tall
    local tongue = math.sin(column * 0.17 + elapsed / 310)
      + math.sin(column * 0.071 - elapsed / 530)
      + 0.6 * math.sin(column * 0.41 + line * 0.35 + elapsed / 130)
    local reach = 0.62 + 0.13 * tongue
    local heat = math.max(0, 1 - up / math.max(0.1, reach))
    return power * (0.1 + 0.95 * heat ^ 1.1)
  end
end

return M
