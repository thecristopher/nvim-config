-- Limbo: spires tear out of a burning sea, a stepping disc opens between them and the Soulsword falls
-- into the rock in front of it. The commits are the embers and every day of work another small disc
-- left open. Pure logic only.
local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")
local kit = require("yggdrasil.opening.actions.kit")
local noise, lay = kit.noise, kit.lay

local M = {}

M.BODY = { spire = 0.85, rock = 0.85, blade = 0.8, hilt = 0.8 }
M.PURE = { blade = true, thread = true, disc = true, rune = true, ember = true }

--- The colors only this world has.
---@param p table<string, string> palette
---@param tone fun(from: string, to: string, share: number): integer
---@return table<string, integer>
function M.colors(p, tone)
  return {
    sky = tone(p.red, p.crust, 0.66),
    water = tone(p.crust, p.red, 0.2),
    spire = tone(p.surface1, p.red, 0.2),
    rock = tone(p.surface2, p.red, 0.12),
    disc = tone(p.yellow, "#FFFFFF", 0.25),
    swirl = tone(p.peach, p.red, 0.3),
    rune = tone(p.yellow, p.peach, 0.4),
    blade = tone(p.yellow, "#FFFFFF", 0.72),
    hilt = tone(p.yellow, p.peach, 0.5),
    ember = tone(p.peach, p.yellow, 0.3),
  }
end

local function plant_spires(scene, unit, random)
  local spires = {}
  for _, side in ipairs({ -1, 1 }) do
    local away = 0.62
    while away * unit < scene.columns + unit * 0.1 do
      local edge = away * unit / scene.columns
      spires[#spires + 1] = {
        x = scene.columns + side * away * unit,
        half = unit * (0.06 + random() * 0.07),
        tall = unit * (0.2 + 0.62 * edge * (0.45 + random() * 0.55)),
        lean = side * -unit * (0.02 + random() * 0.08),
        side = side,
        late = random() * 0.35,
      }
      away = away + 0.1 + random() * 0.12
    end
  end
  return spires
end

-- torn on both sides, the one that faces the disc catches its light
local function draw_spire(layer, spire, ground, tall)
  for up = 0, math.floor(tall) do
    local t = up / tall
    local half = spire.half * (1 - t) ^ 0.75 * (0.75 + 0.5 * noise(math.floor(up / 4), spire.x))
    local middle = spire.x + spire.lean * t * t
    for x = math.floor(middle - half), math.floor(middle + half) do
      local toward = (middle - x) * spire.side / math.max(1, half)
      canvas.dot(layer, x, ground - up, toward > 0.45 and 1 or 0.22 + 0.2 * noise(x, up))
    end
  end
end

local function draw_spires(scene, grow)
  if scene.spires_at == grow then
    return scene.spire_layer
  end
  local layer = canvas.new(scene.columns, scene.lines)
  for _, spire in ipairs(scene.spires) do
    local risen = math.min(1, math.max(0, (grow - spire.late) / (1 - spire.late)))
    if risen > 0.02 then
      draw_spire(layer, spire, scene.unit - 1, spire.tall * risen)
    end
  end
  scene.spires_at, scene.spire_layer = grow, layer
  return layer
end

local function build_mound(scene, unit)
  local layer, half = canvas.new(scene.columns, scene.lines), unit * 0.58
  kit.fill(
    layer,
    scene.columns - half,
    scene.columns + half,
    function(x)
      local side = math.abs(x - scene.columns) / half
      local torn = noise(math.floor(x / 4), 6) * 0.05
      return unit * (0.84 + 0.17 * side ^ 0.8 - torn * (1 - side))
    end,
    unit,
    function(x, y)
      return noise(math.floor(x / 3), math.floor(y / 3)) > 0.6 and 0.9 or 0.35
    end
  )
  return layer
end

---@param scene table
---@param opts { seed: integer, leafage: number, days: integer }
function M.plant(scene, opts)
  local unit, random = scene.water * 4, growth.random(opts.seed + 5)
  scene.unit = unit
  scene.gate = { x = scene.columns, y = unit * 0.43, r = unit * 0.38 }
  scene.spires = plant_spires(scene, unit, random)
  scene.mound = build_mound(scene, unit)
  scene.embers, scene.discs = {}, {}
  for index = 1, math.floor(20 + 150 * opts.leafage) do
    scene.embers[index] = {
      x = random() * scene.columns * 2,
      phase = random(),
      pace = 3800 + random() * 5200,
      sway = 2 + random() * 6,
    }
  end
  -- on a short screen a disc is a smudge, so only a few stay open
  local open = math.min(opts.days, math.floor(unit / 9))
  for index = 1, open do
    local side = random() < 0.5 and -1 or 1
    scene.discs[index] = {
      x = scene.columns + side * (unit * 0.55 + random() * (scene.columns - unit * 0.6)),
      y = unit * (0.1 + random() * 0.5),
      wide = 4 + random() * unit * 0.04,
      beat = random() * 6.28,
      age = index / open,
    }
  end
  scene.gatelight = kit.light(scene, scene.gate.x, scene.gate.y, unit * 0.52, "rune", 1.35)
  scene.firelight = kit.light(scene, scene.columns, unit * 1.05, unit * 0.34, "swirl", 5)
end

local function ring(layer, gate, r, shade, thick)
  local steps = math.max(12, math.floor(r * 7))
  for step = 0, steps do
    local angle = step / steps * 2 * math.pi
    for inward = 0, thick - 1 do
      local far = r - inward
      canvas.dot(layer, gate.x + math.cos(angle) * far, gate.y + math.sin(angle) * far, shade)
    end
  end
end

-- the rings and the star inside them, turning against each other
local function draw_gate(scene, elapsed, open)
  local gate = scene.gate
  local light = canvas.new(scene.columns, scene.lines)
  local runes = canvas.new(scene.columns, scene.lines)
  local r = gate.r * open
  if r < 2 then
    return light, runes
  end
  ring(light, gate, r, 1, gate.r > 24 and 2 or 1)
  ring(light, gate, r * 0.76, 0.6, 1)
  local turn = elapsed / 7000
  for mark = 1, 28 do
    local angle = turn + mark / 28 * 2 * math.pi
    local from, to = 0.81, 0.81 + (mark % 3 == 0 and 0.12 or mark % 2 == 0 and 0.08 or 0.045)
    canvas.line(
      runes,
      { gate.x + math.cos(angle) * r * from, gate.y + math.sin(angle) * r * from },
      { gate.x + math.cos(angle) * r * to, gate.y + math.sin(angle) * r * to },
      0.5,
      1
    )
  end
  local points = {}
  for point = 0, 4 do
    local angle = -turn * 0.6 - math.pi / 2 + point * 2 * math.pi / 5
    points[point] = { gate.x + math.cos(angle) * r * 0.75, gate.y + math.sin(angle) * r * 0.75 }
  end
  for point = 0, 4 do
    canvas.line(runes, points[point], points[(point + 2) % 5], 0.6, 0.75)
  end
  return light, runes
end

-- what lies on the other side, five arms winding inward
local function draw_swirl(scene, elapsed, open)
  local layer, gate = canvas.new(scene.columns, scene.lines), scene.gate
  local dots = math.floor(gate.r * 3.2)
  for arm = 0, 4 do
    for step = 1, dots do
      local far = (step / dots) ^ 0.7
      local angle = arm * 2 * math.pi / 5 + math.log(far + 0.06) * 2.1 - elapsed / 2600
      angle = angle + (noise(step, arm) - 0.5) * 0.7
      local reach = gate.r * 0.96 * far * open
      canvas.dot(
        layer,
        gate.x + math.cos(angle) * reach,
        gate.y + math.sin(angle) * reach,
        1 - far * 0.6
      )
    end
  end
  return layer
end

-- the Soulsword, point down, as high as it still has to fall
local function draw_sword(scene, high)
  local blade = canvas.new(scene.columns, scene.lines)
  local hilt = canvas.new(scene.columns, scene.lines)
  local x, unit = scene.gate.x, scene.unit
  local tip, guard = unit * 0.88 - high, unit * 0.36 - high
  local half = math.max(1, unit * 0.024)
  for y = math.floor(guard), math.floor(tip) do
    local left = tip - y
    local wide = math.min(half, left * 0.35)
    for dx = -math.floor(wide), math.floor(wide) do
      canvas.dot(blade, x + dx, y, dx == 0 and half > 2 and 0.45 or 1)
    end
  end
  local arm, bar = unit * 0.1, math.max(0.6, unit * 0.011)
  canvas.line(hilt, { x - arm, guard - arm * 0.22 }, { x, guard }, bar, 1)
  canvas.line(hilt, { x + arm, guard - arm * 0.22 }, { x, guard }, bar, 1)
  canvas.line(hilt, { x, guard }, { x, guard - unit * 0.12 }, bar, 0.7)
  canvas.line(hilt, { x, guard - unit * 0.13 }, { x, guard - unit * 0.13 }, bar * 1.9, 1)
  return blade, hilt
end

local function draw_embers(scene, elapsed, burning)
  local layer = canvas.new(scene.columns, scene.lines)
  for index, ember in ipairs(scene.embers) do
    if index / #scene.embers <= burning then
      local rise = (elapsed / ember.pace + ember.phase) % 1
      local x = ember.x + math.sin(rise * 8 + ember.phase * 9) * ember.sway
      canvas.dot(layer, x, scene.unit * (1 - rise * 0.95), 1 - rise)
    end
  end
  return layer
end

local function draw_discs(scene, elapsed, wake)
  local layer = canvas.new(scene.columns, scene.lines)
  for _, disc in ipairs(scene.discs) do
    if disc.age <= wake then
      local shade = 0.6 + 0.4 * math.sin(elapsed / 900 + disc.beat)
      for step = 0, 24 do
        local angle = step / 24 * 2 * math.pi
        local x, y = math.cos(angle) * disc.wide, math.sin(angle) * disc.wide * 0.32
        canvas.dot(layer, disc.x + x, disc.y + y, shade)
      end
    end
  end
  return layer
end

---@param scene table
---@param elapsed number
---@param beat fun(name: string): number
---@return table<integer, table> cells, fun(cell: integer): number, string|nil glow
function M.frame(scene, elapsed, beat)
  local cells, grow, wake, open = {}, beat("grow"), beat("wake"), beat("bloom")
  local fallen = beat("thread")
  kit.lay_stars(cells, scene, elapsed)
  lay(cells, draw_swirl(scene, elapsed, open), "swirl", open * (0.5 + 0.35 * wake), true)
  lay(cells, draw_spires(scene, grow), "spire", 0.65 + 0.35 * wake, true)
  local light, runes = draw_gate(scene, elapsed, open)
  lay(cells, runes, "rune", 0.45 + 0.4 * wake)
  lay(cells, light, "disc", 0.7 + 0.3 * wake)
  lay(cells, draw_discs(scene, elapsed, wake), "disc", 0.75)
  lay(cells, scene.mound, "rock", math.min(1, grow * 2) * (0.6 + 0.4 * wake), true)
  if fallen > 0 then
    -- it falls faster and faster
    local blade, hilt = draw_sword(scene, (1 - fallen * fallen) * scene.unit * 1.05)
    lay(cells, blade, "blade", 0.8 + 0.2 * wake, true)
    lay(cells, hilt, "hilt", 0.9, true)
  end
  lay(cells, draw_embers(scene, elapsed, grow), "ember", 0.95)
  -- the blow lights the whole place for a moment
  local flash = wake * (1 - wake) * 2.6
  scene.gatelight.power = open * 0.45 + wake * (0.3 + 0.06 * math.sin(elapsed / 800)) + flash
  scene.firelight.power = grow * (0.6 + 0.12 * math.sin(elapsed / 1100))
  return cells, kit.brightest({ scene.gatelight, scene.firelight })
end

return M
