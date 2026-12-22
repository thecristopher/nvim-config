-- Limgrave: green hills under a misty sky, Stormveil on its cliff, the church in ruins, the Erdtree far
-- behind them and a site of grace whose ray points at it. The commits fill the crown and every day of work
-- is another grace lit on the hills. Pure logic only.
local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")
local kit = require("yggdrasil.opening.actions.kit")
local noise, lay = kit.noise, kit.lay

local M = {}

M.BODY = { far = 0.85, castle = 0.9, hill = 0.9, wood = 0.5 }
M.PURE = { ray = true, light = true, hill = true, castle = true, leaf = true, bud = true }

--- The colors only this world has.
---@param p table<string, string> palette
---@param tone fun(from: string, to: string, share: number): integer
---@return table<string, integer>
function M.colors(p, tone)
  return {
    sky = tone(p.teal, p.crust, 0.5),
    water = tone(p.crust, p.teal, 0.14),
    -- the tree is far away, its gold faded by the air of the fields
    wood = tone(p.peach, p.surface2, 0.35),
    leaf = tone(p.peach, p.text, 0.3),
    bud = tone(p.peach, p.surface2, 0.45),
    dawn = tone(p.teal, p.yellow, 0.45),
    -- Grace is the one thing here that keeps its gold
    light = tone(p.peach, "#FFFFFF", 0.6),
    ray = tone(p.peach, "#FFFFFF", 0.15),
    far = tone(p.surface2, p.teal, 0.32),
    castle = tone(p.surface1, p.overlay0, 0.3),
    hill = tone(p.surface1, p.green, 0.26),
    grass = tone(p.yellow, p.green, 0.3),
  }
end

-- the boughs as short strokes, the ones nearer the ground first
local function plant_boughs(scene, unit, random)
  local x, base, fork = scene.columns, unit * 0.9, unit * 0.42
  local out = {}
  local function bough(from, bend, to, thick, thin, start)
    local px, py = from[1], from[2]
    for step = 1, 26 do
      local t = step / 26
      local nx, ny = kit.curve(from, bend, to, t)
      out[#out + 1] = { px, py, nx, ny, thick + (thin - thick) * t, start + t * (1 - start) }
      px, py = nx, ny
    end
  end
  for strand = -3, 3 do
    local side = strand / 3
    -- the roots flare over the horizon and every strand twists up into its own bough
    local root = { x + side * unit * 0.17, base }
    local waist = { x + side * unit * 0.004, unit * 0.74 }
    local neck = { x + side * unit * 0.03, fork }
    bough(root, waist, neck, unit * 0.02, unit * 0.017, 0)
    local tip = { x + side * unit * (0.6 + random() * 0.1), unit * (0.09 + 0.13 * side * side) }
    bough(neck, { x + side * unit * 0.22, unit * 0.31 }, tip, unit * 0.015, 0.6, 0.5)
    for _ = 1, 3 do
      local t = 0.25 + random() * 0.6
      local fx, fy = kit.curve(neck, { x + side * unit * 0.22, unit * 0.31 }, tip, t)
      local away = { fx + (random() - 0.5) * unit * 0.36, fy - unit * (0.04 + random() * 0.14) }
      bough({ fx, fy }, { (fx + away[1]) / 2, fy }, away, unit * 0.007, 0.5, 0.7)
    end
  end
  table.sort(out, function(a, b)
    return a[6] < b[6]
  end)
  return out
end

-- a crown in clouds, dense where the light gathers and frayed at its rim
local CLOUDS = {
  { 0, 0.2, 0.42, 0.15 },
  { -0.42, 0.27, 0.32, 0.12 },
  { 0.42, 0.27, 0.32, 0.12 },
  { -0.72, 0.35, 0.18, 0.07 },
  { 0.72, 0.35, 0.18, 0.07 },
  { 0, 0.34, 0.5, 0.07 },
}

local function plant_leaves(scene, unit, leafage, random)
  local leaves = {}
  for _ = 1, math.floor(math.min(6500, unit * unit * 0.62) * (0.45 + 0.55 * leafage)) do
    local cloud = CLOUDS[1 + math.floor(random() ^ 1.3 * #CLOUDS)]
    local angle, far = random() * 2 * math.pi, random() ^ 0.62 * 1.08
    local x = scene.columns + (cloud[1] + math.cos(angle) * far * cloud[3]) * unit
    local y = (cloud[2] + math.sin(angle) * far * cloud[4]) * unit
    if y > 1 then
      leaves[#leaves + 1] = {
        x = x,
        y = y,
        tone = random() < 0.3 and 2 or 1,
        shade = math.max(0.25, 1.05 - far * 0.45 - random() * 0.35),
        age = math.min(1, math.abs(x - scene.columns) / unit + far * 0.1),
        sway = random() * 6.28,
      }
    end
  end
  return leaves
end

-- far hills, low in the middle so the tree stands on the horizon
local function far_top(scene, unit)
  return function(x)
    local side = math.abs(x - scene.columns) / scene.columns
    local wave = math.sin(x / unit * 2.3 + 0.6) * 0.03 + math.sin(x / unit * 5.1) * 0.014
    return unit * (0.88 - 0.13 * side + wave)
  end
end

local function near_top(scene, unit)
  return function(x)
    local side = math.abs(x - scene.columns) / scene.columns
    local wave = math.sin(x / unit * 1.7 + 2.4) * 0.018 + math.sin(x / unit * 7.3) * 0.006
    return unit * (0.965 - 0.12 * side ^ 1.5 + wave)
  end
end

local function tower(layer, x, y, wide, tall, roof)
  kit.fill(
    layer,
    x,
    x + wide,
    function(at)
      if roof then
        -- a spire
        return y - tall - math.max(0, wide / 2 - math.abs(at - x - wide / 2)) * 2.6
      end
      return y - tall - (math.floor((at - x) / 2) % 2 == 0 and 2 or 0)
    end,
    y + 6,
    function(at)
      return at - x > wide * 0.72 and 1 or 0.25
    end
  )
end

-- Stormveil on its cliff, the side that faces the tree catches its light
local function build_castle(scene, unit, windows, random)
  local layer = canvas.new(scene.columns, scene.lines)
  local x, y = scene.columns - unit * 1.42, unit * 0.7
  if x < 4 then
    return layer
  end
  kit.fill(
    layer,
    x - unit * 0.1,
    x + unit * 0.62,
    function(at)
      local along = (at - x + unit * 0.1) / (unit * 0.72)
      return y + unit * 0.24 * math.max(0, along - 0.72) * 3.4 + noise(math.floor(at / 3), 4) * 3
    end,
    unit,
    function(at, down)
      return noise(math.floor(at / 2), math.floor(down / 4)) > 0.72 and 0.8 or 0.2
    end
  )
  local towers = {
    { 0, 0.09, 0.2 },
    { 0.07, 0.13, 0.12 },
    { 0.15, 0.07, 0.3, true },
    { 0.2, 0.16, 0.16 },
    { 0.32, 0.055, 0.24, true },
    { 0.36, 0.1, 0.09 },
  }
  for _, t in ipairs(towers) do
    tower(layer, x + t[1] * unit, y, t[2] * unit, t[3] * unit, t[4])
    windows[#windows + 1] = {
      x = x + (t[1] + t[2] * (0.3 + random() * 0.4)) * unit,
      y = y - t[3] * unit * (0.3 + random() * 0.4),
      age = 0.2 + random() * 0.7,
    }
  end
  return layer
end

-- the Church of Elleh: two walls standing, a pointed window in each and the roof long gone
local function build_church(scene, unit, layer)
  local x, wide, tall = scene.columns + unit * 0.98, unit * 0.36, unit * 0.27
  if x + wide > scene.columns * 2 then
    return
  end
  local y = near_top(scene, unit)(x + wide / 2) + 2
  kit.fill(
    layer,
    x,
    x + wide,
    function(at)
      local along = (at - x) / wide
      local gable = along < 0.5 and tall * (0.55 + along * 0.9) or tall * (1.1 - along) * 1.05
      return y - gable - noise(math.floor(at / 2), 8) * unit * 0.03
    end,
    y,
    function(at)
      return at - x < wide * 0.12 and 1 or 0.3
    end
  )
  local gaps = { { 0.3, 0.085, 0.5 }, { 0.62, 0.06, 0.3 } }
  for _, gap in ipairs(gaps) do
    local middle, half, high = x + gap[1] * wide, gap[2] * wide, gap[3] * tall
    for cell in pairs(layer.mask) do
      local cx, cy = cell % scene.columns * 2 + 1, math.floor(cell / scene.columns) * 4 + 2
      local room = half * math.min(1, (cy - (y - tall * 0.12 - high)) / (half * 2.4))
      if cy < y - tall * 0.12 and cy > y - tall * 0.12 - high and math.abs(cx - middle) < room then
        layer.mask[cell], layer.shade[cell] = nil, nil
      end
    end
  end
end

local function build_hills(scene, unit)
  local far = canvas.new(scene.columns, scene.lines)
  kit.fill(far, 0, scene.columns * 2, far_top(scene, unit), unit, function(_, y)
    return 0.9 - (y / unit - 0.75) * 2.4
  end)
  local near, grass = canvas.new(scene.columns, scene.lines), canvas.new(scene.columns, scene.lines)
  local top = near_top(scene, unit)
  build_church(scene, unit, near)
  kit.fill(near, 0, scene.columns * 2, top, unit, 0.35)
  for x = 0, scene.columns * 2 do
    local tall = noise(x, 21) ^ 2 * 4
    for up = 0, math.floor(tall) do
      canvas.dot(grass, x + (up > 1 and 1 or 0), top(x) - 1 - up, 0.35 + up * 0.2)
    end
  end
  return far, near, grass
end

---@param scene table
---@param opts { seed: integer, leafage: number, days: integer }
function M.plant(scene, opts)
  local unit, random = scene.water * 4, growth.random(opts.seed + 5)
  scene.unit, scene.lanterns = unit, {}
  scene.boughs, scene.wood, scene.stamped = plant_boughs(scene, unit, random), nil, 0
  scene.wood = canvas.new(scene.columns, scene.lines)
  scene.leaves = plant_leaves(scene, unit, opts.leafage, random)
  scene.far, scene.hill, scene.grass = build_hills(scene, unit)
  scene.castle = build_castle(scene, unit, scene.lanterns, random)
  local top = near_top(scene, unit)
  for index = 1, opts.days do
    local x = random() * scene.columns * 2
    scene.lanterns[#scene.lanterns + 1] = { x = x, y = top(x) - 1, age = index / opts.days }
  end
  local x = scene.columns - unit * 0.52
  scene.grace = { x, top(x) - 1 }
  scene.dawnlight = kit.light(scene, scene.columns, unit * 0.3, unit * 0.62, "dawn", 1.7)
  scene.gracelight = kit.light(scene, x, top(x) - 4, unit * 0.14, "light", 1.2)
end

local function draw_boughs(scene, grown)
  while scene.stamped < #scene.boughs and scene.boughs[scene.stamped + 1][6] <= grown do
    scene.stamped = scene.stamped + 1
    local s = scene.boughs[scene.stamped]
    canvas.line(scene.wood, { s[1], s[2] }, { s[3], s[4] }, s[5], 0.6 + 0.4 * noise(s[1], s[2]))
  end
end

local function draw_leaves(scene, elapsed, bloom)
  local out = { canvas.new(scene.columns, scene.lines), canvas.new(scene.columns, scene.lines) }
  local ground = scene.unit * 0.95
  for index, leaf in ipairs(scene.leaves) do
    if leaf.age <= bloom * 1.05 then
      local wind = math.sin(elapsed / 1100 + leaf.x / 30 + leaf.sway * 0.3)
      local x, y = leaf.x + (wind > 0.5 and 1 or wind < -0.5 and -1 or 0), leaf.y
      if index % 60 == 0 then
        -- the golden leaves that fall over the whole land
        local fall = (elapsed / 9000 + leaf.sway) % 1
        x = x + (leaf.x - scene.columns) * fall * 1.1 + math.sin(fall * 16 + leaf.sway) * 6
        y = y + fall * (ground - y)
      end
      canvas.dot(out[leaf.tone], x, y, leaf.shade)
    end
  end
  return out
end

-- the ray of grace, whole once it arrives with a brighter pulse running along it
local function draw_ray(scene, climbed, elapsed)
  local layer = canvas.new(scene.columns, scene.lines)
  local from, unit = scene.grace, scene.unit
  local to = { scene.columns - unit * 0.06, unit * 0.8 }
  local bend = { from[1] + unit * 0.1, unit * 0.68 }
  local pulse = elapsed / 2600 % 1
  local steps = math.floor(unit * 0.8)
  for step = 0, math.floor(steps * climbed) do
    local t = step / steps
    local near = math.max(0, 1 - math.abs(t - pulse) * 7)
    if near > 0.1 or step % 3 ~= 0 then
      local x, y = kit.curve(from, bend, to, t)
      canvas.dot(layer, x, y, 0.35 + 0.65 * near)
    end
  end
  return layer
end

-- the grace itself: motes winding up out of the ground
local function draw_grace(scene, elapsed, lit)
  local layer, high = canvas.new(scene.columns, scene.lines), scene.unit * 0.13
  for mote = 1, 16 do
    local rise = (elapsed / 2400 + mote / 16) % 1
    local x = math.sin(rise * 9 + mote * 2.4) * (1 - rise) * scene.unit * 0.035
    canvas.dot(layer, scene.grace[1] + x, scene.grace[2] - rise * high * lit, 1 - rise * 0.7)
  end
  return layer
end

---@param scene table
---@param elapsed number
---@param beat fun(name: string): number
---@return table<integer, table> cells, fun(cell: integer): number, string|nil glow
function M.frame(scene, elapsed, beat)
  local cells, grow, wake, bloom = {}, beat("grow"), beat("wake"), beat("bloom")
  local lit = 0.45 + 0.55 * wake
  draw_boughs(scene, grow)
  kit.lay_stars(cells, scene, elapsed)
  lay(cells, scene.wood, "wood", lit)
  local leaves = draw_leaves(scene, elapsed, bloom)
  lay(cells, leaves[2], "bud", lit)
  lay(cells, leaves[1], "leaf", lit)
  local dawn = math.min(1, grow * 2.5)
  lay(cells, scene.far, "far", dawn * (0.5 + 0.5 * wake), true)
  lay(cells, scene.castle, "castle", dawn * (0.6 + 0.4 * wake), true)
  lay(cells, scene.hill, "hill", dawn * (0.6 + 0.4 * wake), true)
  lay(cells, scene.grass, "grass", dawn * lit)
  kit.lay_lanterns(cells, scene, scene.lanterns, wake, elapsed)
  lay(cells, draw_ray(scene, beat("thread"), elapsed), "ray", 0.9)
  lay(cells, draw_grace(scene, elapsed, dawn), "light", dawn)
  scene.dawnlight.power = 0.4 * bloom + wake * (0.8 + 0.06 * math.sin(elapsed / 1500))
  scene.gracelight.power = dawn * (0.8 + 0.2 * math.sin(elapsed / 700))
  return cells, kit.brightest({ scene.dawnlight, scene.gracelight })
end

return M
