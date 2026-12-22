-- The World Tree: it grows out of its island, the thread of light climbs it to the world of the week and
-- the nine worlds light up. Pure logic only.
local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")
local kit = require("yggdrasil.opening.actions.kit")
local noise, lay = kit.noise, kit.lay

local M = {}

-- how much of its own color a cell full of bark keeps behind it
M.BODY = { bark = 0.3 }
-- the tones no light tints
M.PURE = { thread = true }

local DUSK = 0.42
-- a world nobody can enter yet, just enough to see that something hangs there
local SEALED = 0.2

-- the bark as short strokes from the oldest wood to the last twig
local function strokes(tree)
  local out = {}
  for _, node in ipairs(tree.nodes) do
    local parent = node.parent and tree.nodes[node.parent]
    if parent then
      local up = (tree.shape.ground - node.y) / tree.shape.ground
      local flare = 1 + 1.3 * math.exp(-up * 16)
      local r = node.age < 40 and node.r * flare or node.r
      out[#out + 1] = { parent.x, parent.y, node.x, node.y, r, node.age / tree.oldest }
    end
  end
  -- the roots come first, spreading over the island
  for index = -4, 4 do
    if index ~= 0 then
      local x, y = tree.shape.center + index * tree.shape.trunk * 0.35, tree.shape.ground - 3
      local far = index * tree.shape.trunk * 1.15
      for step = 1, 14 do
        local t = step / 14
        local nx = x + far * t
        local ny = tree.shape.ground - 3 + 6 * t * t + math.sin(t * 7 + index) * 1.2
        local px, py = out.px or x, out.py or y
        out[#out + 1] = { px, py, nx, ny, tree.shape.trunk * 0.32 * (1 - t) + 0.7, t * 0.15 }
        out.px, out.py = nx, ny
      end
      out.px, out.py = nil, nil
    end
  end
  table.sort(out, function(a, b)
    return a[6] < b[6]
  end)
  return out
end

-- one stroke of bark, round in the light that falls from the upper left, cracked in the shade
local function stamp(wood, s)
  local length = math.max(math.abs(s[3] - s[1]), math.abs(s[4] - s[2]), 1)
  local r = s[5]
  local reach = math.floor(r)
  for step = 0, length do
    local x = s[1] + (s[3] - s[1]) * step / length
    local y = s[2] + (s[4] - s[2]) * step / length
    for dy = -reach, reach do
      for dx = -reach, reach do
        if dx * dx + dy * dy <= r * r then
          local round = r < 1.5 and 0.75 or 0.62 - 0.42 * (dx / r) - 0.12 * (dy / r)
          local px, py = math.floor(x + dx), math.floor(y + dy)
          local crack = r > 2.5 and noise(px, math.floor(py / 5)) > round + 0.35
          if not crack then
            canvas.dot(wood, px, py, round)
          end
        end
      end
    end
  end
end

local function find_leaves(tree, fullness, lanterns, seed)
  local random = growth.random(seed + 7)
  local leaves, tips = {}, {}
  -- a small tree keeps its leaves closer to the twig, or its crown turns into dust
  local spread = math.max(0.6, math.min(1, tree.shape.ground / 110))
  for _, node in ipairs(tree.nodes) do
    if node.carries <= 5 and node.age > 30 then
      tips[#tips + 1] = node
    end
  end
  for _, node in ipairs(tips) do
    for _ = 1, 8 do
      local x, y = node.x + (random() - 0.5) * 19 * spread, node.y + (random() - 0.5) * 12 * spread
      if random() < fullness and not growth.inside_world(tree.worlds, x, y) then
        leaves[#leaves + 1] = {
          x = x,
          y = y,
          age = node.age / tree.oldest,
          tone = random() < 0.24 and 2 or 1,
          shade = 0.45 + random() * 0.55,
          sway = random() * 6.28,
        }
      end
    end
  end
  local lit = {}
  for index = 1, math.min(lanterns, #tips) do
    local node = tips[1 + math.floor(random() * #tips)]
    lit[index] = { x = node.x, y = node.y + 3, age = index / lanterns }
  end
  return leaves, lit
end

-- how strongly the thread lights each cell, and how far up the thread that light comes from
local function light_map(scene)
  local thread = scene.tree.thread
  local reach = scene.tree.shape.trunk * 2.6
  local glow, from = {}, {}
  for line = 0, scene.water - 1 do
    for column = 0, scene.columns - 1 do
      local x, y = column * 2 + 1, line * 4 + 2
      local best, near = 0, reach * reach * 4
      for at = 1, #thread do
        local gap = (thread[at][1] - x) ^ 2 + (thread[at][2] - y) ^ 2
        if gap < near then
          best, near = at, gap
        end
      end
      if best > 0 then
        local cell = line * scene.columns + column
        glow[cell] = math.exp(-near / (reach * reach * 0.55))
        from[cell] = best / #thread
      end
    end
  end
  scene.glow, scene.glow_from = glow, from
end

-- a disc per world with a small horizon inside, dimmer toward its edge
local function hang(scene)
  scene.discs = {}
  for index, world in ipairs(scene.tree.worlds) do
    local disc = canvas.new(scene.columns, scene.lines)
    local r = world.r
    for dy = -math.ceil(r), math.ceil(r) do
      for dx = -math.ceil(r), math.ceil(r) do
        local far = math.sqrt(dx * dx + dy * dy) / r
        local ridge = r * (0.15 + 0.35 * noise(math.floor(dx / 2), index) - 0.3 * math.abs(dx) / r)
        local land = dy > r * 0.45 - ridge
        if far <= 1 and (far > 0.84 or land or noise(dx + index, dy) > 0.45) then
          canvas.dot(disc, world.x + dx, world.y + dy, land and 0.6 or 1)
        end
      end
    end
    scene.discs[index] = disc
  end
end

local function grow_wood(scene, grown)
  while scene.stamped < #scene.strokes and scene.strokes[scene.stamped + 1][6] <= grown do
    scene.stamped = scene.stamped + 1
    stamp(scene.wood, scene.strokes[scene.stamped])
  end
end

-- the island the roots hold
local function draw_island(scene)
  if scene.island then
    return
  end
  scene.island = canvas.new(scene.columns, scene.lines)
  local shape = scene.tree.shape
  local half = shape.reach * 0.62
  for dx = -math.floor(half), math.floor(half) do
    local tall = 8 * (1 - (dx / half) ^ 2) + noise(math.floor(dx / 3), 5) * 2.5
    for up = 0, math.floor(tall) do
      if noise(dx, up) > 0.22 then
        canvas.dot(scene.island, shape.center + dx, scene.water * 4 - 1 - up, 0.3 + up / 14)
      end
    end
  end
end

-- the crown at this moment: leaves sway a dot, the ones let go fall to the water
local function draw_leaves(scene, elapsed, bloom)
  local out = { canvas.new(scene.columns, scene.lines), canvas.new(scene.columns, scene.lines) }
  for index, leaf in ipairs(scene.leaves) do
    if leaf.age * 0.85 + leaf.sway * 0.02 <= bloom then
      local wind = math.sin(elapsed / 900 + leaf.x / 38 + leaf.sway * 0.25)
      local x, y = leaf.x + (wind > 0.45 and 1 or wind < -0.45 and -1 or 0), leaf.y
      if index % 160 == 0 then
        local fall = (elapsed / 5200 + leaf.sway) % 1
        y = y + fall * (scene.water * 4 - 2 - y)
        x = x + math.sin(fall * 14 + leaf.sway) * 7
      end
      canvas.dot(out[leaf.tone], x, y, leaf.shade)
    end
  end
  return out
end

local function draw_thread(scene, climbed)
  local out, thread = canvas.new(scene.columns, scene.lines), scene.tree.thread
  local last = math.floor(climbed * (#thread - 1) + 0.5) + 1
  for at = 2, last do
    canvas.line(out, thread[at - 1], thread[at], 0.6, 1)
  end
  return out, climbed > 0 and climbed < 1 and thread[last] or nil
end

-- the world of this week burns and breathes, the ones waiting for their turn stay softer
local function world_light(scene, index, elapsed)
  if scene.sealed[index] then
    return SEALED
  end
  if not scene.here then
    return 1
  end
  return index == scene.here and 0.92 + 0.08 * math.sin(elapsed / 900) or 0.62
end

-- everything above the water, back to front, as { dots, tone, light }
local function gather(scene, elapsed, light, beat)
  local cells = {}
  kit.lay_stars(cells, scene, elapsed)
  lay(cells, scene.island, "ground", light)
  lay(cells, scene.wood, "bark", light)
  local wake = beat("wake")
  local grown = beat("grow")
  for index, disc in ipairs(scene.discs) do
    local lit = math.min(1, math.max(0, wake * 2.2 - index * 0.13))
    local strength = (0.16 + 0.84 * lit) * grown * world_light(scene, index, elapsed)
    lay(cells, disc, "world" .. index, strength, true)
  end
  local leaves = draw_leaves(scene, elapsed, beat("bloom"))
  lay(cells, leaves[1], "leaf", light)
  lay(cells, leaves[2], "bud", light)
  for _, lantern in ipairs(scene.lanterns) do
    if lantern.age <= wake then
      local cell = math.floor(lantern.y / 4) * scene.columns + math.floor(lantern.x / 2)
      cells[cell] = { 54, "light", 0.8 + 0.2 * math.sin(elapsed / 500 + lantern.x) }
    end
  end
  local thread, tip = draw_thread(scene, beat("thread"))
  lay(cells, thread, "thread", 1)
  return cells, tip
end

-- how much of the thread's light reaches a cell, more around the spark at its tip
local function glow_at(scene, cell, climbed, tip)
  local glow = scene.glow[cell]
  local lit = glow and scene.glow_from[cell] <= climbed and glow or 0
  if tip then
    local x, y = cell % scene.columns * 2 + 1, math.floor(cell / scene.columns) * 4 + 2
    local gap = (tip[1] - x) ^ 2 + (tip[2] - y) ^ 2
    lit = math.max(lit, 1.4 * math.exp(-gap / 130))
  end
  return lit
end

--- Plants the tree, everything that never changes while it plays.
---@param scene table
---@param opts table see plant in yggdrasil/opening/actions
function M.plant(scene, opts)
  scene.tree = growth.grow(scene.columns * 2, scene.water * 4 - 6, opts.seed, opts.here)
  scene.strokes = strokes(scene.tree)
  scene.wood = canvas.new(scene.columns, scene.lines)
  scene.stamped = 0
  scene.leaves, scene.lanterns = find_leaves(scene.tree, opts.leafage, opts.days, opts.seed)
  hang(scene)
  light_map(scene)
end

--- Points the thread at another world.
---@param scene table
---@param here integer
function M.aim(scene, here)
  scene.here = here
  scene.tree.thread = growth.find_thread(scene.tree.nodes, scene.tree.worlds[here])
  light_map(scene)
end

--- What the tree shows at a moment.
---@param scene table
---@param elapsed number
---@param beat fun(name: string): number how far each beat has come
---@return table<integer, table> cells, fun(cell: integer): number, string|nil glow
function M.frame(scene, elapsed, beat)
  grow_wood(scene, beat("grow"))
  draw_island(scene)
  local climbed = beat("thread")
  local cells, tip = gather(scene, elapsed, DUSK + (1 - DUSK) * beat("wake"), beat)
  return cells, function(cell)
    return glow_at(scene, cell, climbed, tip), "thread"
  end
end

return M
