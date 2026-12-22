-- The Shadowfell: broken islands rise out of the dark, the steps between them find their place and
-- Shar's disc slides over the moon until only its ring is left. The commits are the souls that circle
-- it and every day of work a lantern on the ruins. Pure logic only.
local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")
local kit = require("yggdrasil.opening.actions.kit")
local noise, lay = kit.noise, kit.lay

local M = {}

M.BODY = { void = 1, moon = 0.55, stone = 0.7, ruin = 0.55 }
M.PURE = { void = true, moon = true, corona = true, thread = true }

--- The colors only this world has.
---@param p table<string, string> palette
---@param tone fun(from: string, to: string, share: number): integer
---@return table<string, integer>
function M.colors(p, tone)
  return {
    sky = tone(p.mauve, p.crust, 0.62),
    water = tone(p.crust, p.mauve, 0.1),
    void = tone(p.crust, "#000000", 0.75),
    moon = tone(p.yellow, "#FFFFFF", 0.4),
    corona = tone(p.yellow, "#FFFFFF", 0.15),
    soul = tone(p.mauve, p.lavender, 0.4),
    stone = tone(p.surface2, p.mauve, 0.22),
    ruin = tone(p.overlay2, p.yellow, 0.35),
  }
end

local function round(scene, x, y, r, inner)
  local layer = canvas.new(scene.columns, scene.lines)
  for dy = -math.ceil(r), math.ceil(r) do
    for dx = -math.ceil(r), math.ceil(r) do
      local far = math.sqrt(dx * dx + dy * dy)
      if far <= r and far >= (inner or 0) then
        canvas.dot(layer, x + dx, y + dy, 1)
      end
    end
  end
  return layer
end

-- the light that escapes around the disc, in three layers so it breathes unevenly
local function plant_corona(scene, moon, random)
  local layers = {}
  for index = 1, 3 do
    layers[index] = canvas.new(scene.columns, scene.lines)
  end
  for _ = 1, math.floor(moon.r * 34) do
    local angle = random() * 2 * math.pi
    local ridge = math.max(0, math.sin(angle * 5 + 1) * math.sin(angle * 11 + 2))
    local far = 1.03 + random() ^ 2.4 * (0.24 + 0.6 * ridge)
    local x, y = moon.x + math.cos(angle) * moon.r * far, moon.y + math.sin(angle) * moon.r * far
    canvas.dot(layers[math.floor(angle * 4) % 3 + 1], x, y, math.max(0, 1.1 - (far - 1) * 1.6))
  end
  return layers
end

-- a rock that hangs in the air: flat on top, torn underneath
local function rock(dots, x, y, half, depth)
  for dx = -math.floor(half), math.floor(half) do
    local edge = 1 - (math.abs(dx) / half) ^ 1.6
    local torn = 0.55 + 0.6 * noise(math.floor(dx / 3), x) + 0.25 * noise(dx, x)
    for down = 0, math.floor(depth * edge * torn) do
      local shade = down < 2 and 1 or math.max(0.1, 0.62 - down / depth * 0.7)
      if down < 2 or noise(x + dx, down) > 0.14 then
        dots[#dots + 1] = { x + dx, y + down, shade, "stone" }
      end
    end
  end
end

local function block(dots, x, y, wide, tall, broken)
  for dx = 0, math.max(1, math.floor(wide)) - 1 do
    local top = broken and math.floor(noise(dx, x) * wide * 0.9) or 0
    for up = 0, math.floor(tall) - top do
      -- fluted: the light catches one side of the shaft
      dots[#dots + 1] = { x + dx, y - up, dx < wide * 0.4 and 1 or 0.4, "ruin" }
    end
  end
end

local function pillar(dots, x, y, wide, tall, broken)
  block(dots, x - wide / 2, y, wide, tall, broken)
  block(dots, x - wide * 0.9, y, wide * 1.8, math.max(1, wide * 0.4))
  if not broken then
    block(dots, x - wide * 0.9, y - tall, wide * 1.8, math.max(1, wide * 0.4))
  end
end

-- the temple under the moon: a nave with no roof, whole on one side and fallen on the other
local function temple(island, unit)
  local dots, x, y = island.dots, island.x, island.y
  local wide = math.max(2, unit * 0.034)
  for step = 1, 3 do
    block(dots, x - unit * (0.46 - step * 0.04), y - step, unit * (0.92 - step * 0.08), 1)
  end
  for index, side in ipairs({ 0.4, 0.29, 0.18 }) do
    local tall = unit * (0.17 + index * 0.028)
    pillar(dots, x - unit * side, y - 3, wide, tall)
    pillar(dots, x + unit * side, y - 3, wide, tall * ({ 0.4, 0.85, 0.6 })[index], true)
  end
  -- the beam that still holds
  for dx = -math.floor(unit * 0.42), -math.floor(unit * 0.27) do
    for up = 0, math.max(1, math.floor(unit * 0.02)) do
      dots[#dots + 1] = { x + dx, y - 3 - unit * 0.21 - up, 0.9, "ruin" }
    end
  end
  -- the altar
  block(dots, x - unit * 0.035, y - 3, unit * 0.07, unit * 0.045)
end

local function plant_islands(scene, seed)
  local unit, middle = scene.water * 4, scene.columns
  local main =
    { x = math.floor(middle), y = math.floor(unit * 0.8), half = unit * 0.6, dots = {}, late = 0 }
  rock(main.dots, main.x, main.y, main.half, unit * 0.2)
  temple(main, unit)
  local islands = { main }
  local random = growth.random(seed + 11)
  for _, side in ipairs({ -1, 1 }) do
    local away = 1.0
    while middle + away * unit < scene.columns * 2 - unit * 0.12 and #islands < 9 do
      local half = unit * (0.14 + random() * 0.14)
      local island = {
        x = math.floor(middle + side * away * unit),
        y = math.floor(unit * (0.5 + random() * 0.3)),
        half = half,
        dots = {},
        late = 0.1 + random() * 0.35,
      }
      rock(island.dots, island.x, island.y, half, half * 0.95)
      for _ = 1, 2 do
        local x, wide = island.x + (random() - 0.5) * half * 1.3, math.max(2, unit * 0.026)
        pillar(island.dots, x, island.y, wide, unit * (0.06 + random() * 0.14), random() < 0.6)
      end
      islands[#islands + 1] = island
      away = away + 0.46 + random() * 0.3
    end
  end
  return islands
end

-- the steps that hang between the nearest ruin and the temple
local function plant_steps(islands)
  local main, near = islands[1], islands[2]
  if not near then
    return {}
  end
  local steps = {}
  for index = 1, 9 do
    local x, y = kit.curve(
      { near.x + near.half, near.y },
      { (near.x + main.x) / 2, math.max(near.y, main.y) + 6 },
      { main.x - main.half, main.y },
      (index - 0.5) / 9
    )
    steps[index] = { x, y }
  end
  return steps
end

local function hang_lanterns(islands, days, random)
  local lanterns = {}
  for index = 1, days do
    local island = islands[1 + math.floor(random() * #islands)]
    lanterns[index] = {
      x = island.x + (random() * 2 - 1) * island.half * 0.8,
      y = island.y - 2,
      age = index / days,
    }
  end
  return lanterns
end

---@param scene table
---@param opts { seed: integer, leafage: number, days: integer }
function M.plant(scene, opts)
  local unit, random = scene.water * 4, growth.random(opts.seed + 5)
  local moon = { x = scene.columns, y = unit * 0.36, r = unit * 0.27 }
  scene.moon = moon
  scene.disc = round(scene, moon.x, moon.y, moon.r)
  scene.ring = round(scene, moon.x, moon.y, moon.r * 1.045, moon.r * 0.96)
  scene.corona = plant_corona(scene, moon, random)
  scene.islands = plant_islands(scene, opts.seed)
  scene.steps = plant_steps(scene.islands)
  scene.lanterns = hang_lanterns(scene.islands, opts.days, random)
  scene.souls = {}
  for index = 1, math.floor(20 + 170 * opts.leafage) do
    scene.souls[index] = {
      angle = random() * 2 * math.pi,
      far = 1.35 + random() ^ 1.6 * 0.95,
      pace = 5200 + random() * 3600,
      shade = 0.4 + random() * 0.6,
    }
  end
  scene.moonlight = kit.light(scene, moon.x, moon.y, moon.r * 2.1, "corona", 1.35)
end

-- the bright moon and how much of it Shar's disc hides
local function lay_moon(cells, scene, covered, light)
  local moon = scene.moon
  local shadow = moon.x + (1 - covered) * moon.r * 2.1
  local high = moon.y - (1 - covered) * moon.r * 0.5
  for cell, mask in pairs(scene.disc.mask) do
    local x = cell % scene.columns * 2 + 1
    local y = math.floor(cell / scene.columns) * 4 + 2
    local hidden = covered >= 1 or (x - shadow) ^ 2 + (y - high) ^ 2 < moon.r * moon.r
    cells[cell] = { mask, hidden and "void" or "moon", hidden and 1 or light }
  end
end

local function lay_souls(cells, scene, elapsed, bloom)
  local layer, moon = canvas.new(scene.columns, scene.lines), scene.moon
  for index, soul in ipairs(scene.souls) do
    if index / #scene.souls <= bloom then
      local angle = soul.angle + elapsed / soul.pace
      local reach = moon.r * soul.far
      local x = moon.x + math.cos(angle) * reach
      local y = moon.y + math.sin(angle) * reach * 0.24 - math.cos(angle) * reach * 0.16
      -- nothing shines in front of her disc
      local eclipsed = (x - moon.x) ^ 2 + (y - moon.y) ^ 2 < (moon.r * 1.08) ^ 2
      if not eclipsed and y < scene.water * 4 then
        canvas.dot(layer, x, y, soul.shade)
      end
    end
  end
  for cell, mask in pairs(layer.mask) do
    cells[cell] = { mask, "soul", 0.5 + 0.5 * layer.shade[cell] }
  end
end

-- the islands where they float now, drawn again only when one moved a dot
local function draw_islands(scene, elapsed, grow)
  local places, key = {}, {}
  for index, island in ipairs(scene.islands) do
    local risen = math.min(1, math.max(0, (grow - island.late) / (1 - island.late)))
    local float = index > 1 and math.sin(elapsed / 1900 + index * 1.7) * 1.4 or 0
    places[index] = math.floor((1 - risen) ^ 2 * scene.water * 4 + float + 0.5)
    key[index] = places[index]
  end
  local now = table.concat(key, ",")
  if scene.floating ~= now then
    scene.floating = now
    scene.rocks = {
      stone = canvas.new(scene.columns, scene.lines),
      ruin = canvas.new(scene.columns, scene.lines),
    }
    for index, island in ipairs(scene.islands) do
      for _, dot in ipairs(island.dots) do
        local y = dot[2] + places[index]
        if y < scene.water * 4 then
          canvas.dot(scene.rocks[dot[4]], dot[1], y, dot[3])
        end
      end
    end
  end
  return scene.rocks
end

local function draw_steps(scene, climbed, elapsed)
  local layer = canvas.new(scene.columns, scene.lines)
  local wide = math.max(2, scene.water * 0.12)
  for index, step in ipairs(scene.steps) do
    if index / #scene.steps <= climbed then
      local y = step[2] + math.sin(elapsed / 1300 + index) * 0.9
      canvas.line(layer, { step[1] - wide, y }, { step[1] + wide, y }, 0.6, 0.7)
    end
  end
  return layer
end

---@param scene table
---@param elapsed number
---@param beat fun(name: string): number
---@return table<integer, table> cells, fun(cell: integer): number, string|nil glow
function M.frame(scene, elapsed, beat)
  local cells, wake, covered = {}, beat("wake"), beat("thread")
  local shown = beat("bloom")
  kit.lay_stars(cells, scene, elapsed)
  local corona = 0.45 * covered + 0.55 * wake
  for index, layer in ipairs(scene.corona) do
    local breath = 0.78 + 0.22 * math.sin(elapsed / 850 + index * 2.1)
    -- dimmer than the sky it would read as soot around the moon
    if corona > 0.2 then
      lay(cells, layer, "corona", corona * breath, true)
    end
  end
  lay_moon(cells, scene, covered, 0.9 * shown)
  lay(cells, scene.ring, "corona", shown * (0.35 + 0.65 * wake), false)
  lay_souls(cells, scene, elapsed, shown)
  local rocks = draw_islands(scene, elapsed, beat("grow"))
  local lit = 0.5 + 0.5 * wake
  lay(cells, rocks.stone, "stone", lit, true)
  lay(cells, rocks.ruin, "ruin", lit, true)
  lay(cells, draw_steps(scene, covered, elapsed), "thread", 0.4 + 0.5 * wake)
  kit.lay_lanterns(cells, scene, scene.lanterns, wake, elapsed)
  -- the full moon lights the place, its eclipse leaves a dimmer and colder light
  scene.moonlight.power = shown * (1 - 0.75 * covered)
    + wake * (0.7 + 0.08 * math.sin(elapsed / 1400))
  return cells, kit.brightest({ scene.moonlight })
end

return M
