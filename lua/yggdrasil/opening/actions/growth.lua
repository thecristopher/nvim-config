-- Grows the World Tree: buds scattered over the crown pull the branches toward them, each branch
-- as thick as what it carries. The same seed always grows the same tree. Pure logic only.
local M = {}

-- the nine worlds around the trunk, as shares of the crown: across, up from the ground and size
M.WORLDS = {
  { 0, 0.88, 1.35 },
  { -0.46, 0.84, 1 },
  { 0.46, 0.84, 1 },
  { -0.72, 0.6, 1 },
  { 0.72, 0.6, 1 },
  { -0.36, 0.6, 0.9 },
  { 0.36, 0.6, 0.9 },
  { -0.62, 0.36, 0.9 },
  { 0.62, 0.36, 0.9 },
}

local BUDS = 900
-- how long each piece of branch is, shorter on a small tree so its twigs do not curl
local STEP = { min = 1.2, max = 2.5, share = 1 / 46 }
local MAX_ROUNDS = 220
-- how far a bud pulls, as a share of the crown: short, so boughs fork late instead of fanning out
local PULL = 0.2

--- A stream of numbers from 0 to 1 that only depends on its seed.
---@param seed integer
---@return fun(): number
function M.random(seed)
  local state = seed % 2147483646 + 1
  return function()
    state = state * 16807 % 2147483647
    return state / 2147483647
  end
end

local function add(nodes, x, y, parent)
  local node = { x = x, y = y, parent = parent, carries = 0, children = 0 }
  node.age = parent and nodes[parent].age + 1 or 0
  if parent then
    nodes[parent].children = nodes[parent].children + 1
  end
  nodes[#nodes + 1] = node
  return #nodes
end

-- where the worlds hang, in dots
local function hang_worlds(shape)
  local worlds = {}
  for index, spot in ipairs(M.WORLDS) do
    worlds[index] = {
      x = shape.center + spot[1] * shape.reach,
      y = shape.ground * (1 - spot[2]),
      r = shape.world * spot[3],
    }
  end
  return worlds
end

--- Whether a dot falls on a world or right beside it.
function M.inside_world(worlds, x, y)
  for _, world in ipairs(worlds) do
    if (x - world.x) ^ 2 + (y - world.y) ^ 2 < (world.r + 4) ^ 2 then
      return true
    end
  end
  return false
end

local function scatter_buds(shape, worlds, random)
  local buds = {}
  local middle, tall = shape.ground * 0.42, shape.ground * 0.4
  for _ = 1, BUDS * 4 do
    if #buds >= BUDS then
      break
    end
    local across, up = random() * 2 - 1, random() * 2 - 1
    local x, y = shape.center + across * shape.reach, middle + up * tall
    -- a dome: full on top, hollow under the lowest boughs where the trunk shows
    local hollow = up > 0.3 and math.abs(across) < 0.3 + up * 0.25
    if across * across + up * up < 1 and not hollow and not M.inside_world(worlds, x, y) then
      buds[#buds + 1] = { x = x, y = y, near = math.huge }
    end
  end
  return buds
end

-- tells every bud about a new piece of branch, and drops the ones it reached
local function notice(buds, nodes, first, reached)
  for index = #buds, 1, -1 do
    local bud = buds[index]
    for at = first, #nodes do
      local gap = (nodes[at].x - bud.x) ^ 2 + (nodes[at].y - bud.y) ^ 2
      if gap < bud.near then
        bud.near, bud.node = gap, at
      end
    end
    if bud.near < reached * reached then
      buds[index] = buds[#buds]
      buds[#buds] = nil
    end
  end
end

-- the buds near enough to pull, or the closest one when none is
local function pulling(buds, reach)
  local near, closest = {}, nil
  for _, bud in ipairs(buds) do
    if bud.near < reach * reach then
      near[#near + 1] = bud
    elseif not closest or bud.near < closest.near then
      closest = bud
    end
  end
  return #near > 0 and near or { closest }
end

local function grow_round(buds, nodes, random, reach, step)
  local pulls = {}
  for _, bud in ipairs(pulling(buds, reach)) do
    local node = nodes[bud.node]
    local gap = math.sqrt(bud.near)
    local pull = pulls[bud.node] or { 0, 0 }
    pull[1] = pull[1] + (bud.x - node.x) / gap
    pull[2] = pull[2] + (bud.y - node.y) / gap
    pulls[bud.node] = pull
  end
  local first = #nodes + 1
  -- in order, since pairs would grow another tree every time
  for at = 1, first - 1 do
    local pull = pulls[at]
    if pull and nodes[at].children < 3 then
      local x, y = pull[1] + random() * 0.7 - 0.35, pull[2] + random() * 0.7 - 0.35
      local length = math.max(0.001, math.sqrt(x * x + y * y))
      add(nodes, nodes[at].x + x / length * step, nodes[at].y + y / length * step, at)
    end
  end
  return first
end

local function raise_trunk(shape, nodes)
  local top = shape.ground * 0.55
  local last
  for y = shape.ground, top, -shape.step do
    local up = (shape.ground - y) / (shape.ground - top)
    local sway = math.sin(up * math.pi * 1.7) * shape.trunk * 0.4
    last = add(nodes, shape.center + sway, y, last)
  end
end

local function thicken(nodes, trunk)
  for at = #nodes, 1, -1 do
    local node = nodes[at]
    node.carries = math.max(1, node.carries)
    if node.parent then
      nodes[node.parent].carries = nodes[node.parent].carries + node.carries
    end
  end
  local all = nodes[1].carries
  for _, node in ipairs(nodes) do
    node.r = 0.5 + (trunk - 0.5) * (node.carries / all) ^ 0.7
  end
end

--- The way from the ground up to a world.
---@param nodes table[]
---@param world { x: number, y: number, r: number }
---@return number[][] path from the ground, each point as x and y
function M.find_thread(nodes, world)
  local best, near = 1, math.huge
  for at, node in ipairs(nodes) do
    local gap = (node.x - world.x) ^ 2 + (node.y - world.y - world.r) ^ 2
    if gap < near then
      best, near = at, gap
    end
  end
  local path = { { world.x, world.y + world.r } }
  while best do
    table.insert(path, 1, { nodes[best].x, nodes[best].y })
    best = nodes[best].parent
  end
  return path
end

--- Grows a tree on a canvas of dots.
---@param width integer dots
---@param ground integer dots from the top down to where the trunk stands
---@param seed integer
---@param here? integer the world its thread climbs to, the one on top by default
---@return table tree nodes, worlds, thread, shape and oldest, the age of its last twig
function M.grow(width, ground, seed, here)
  local random = M.random(seed)
  local shape = {
    center = width / 2,
    ground = ground,
    reach = math.min(width * 0.46, ground * 1.15),
    trunk = math.max(3, math.min(width * 0.042, ground * 0.095)),
    world = math.max(3, math.min(width * 0.03, ground * 0.07)),
    step = math.max(STEP.min, math.min(STEP.max, ground * STEP.share)),
  }
  local worlds, nodes = hang_worlds(shape), {}
  raise_trunk(shape, nodes)
  local buds = scatter_buds(shape, worlds, random)
  notice(buds, nodes, 1, shape.step * 2)
  for _ = 1, MAX_ROUNDS do
    if #buds == 0 then
      break
    end
    local first = grow_round(buds, nodes, random, shape.reach * PULL, shape.step)
    if first > #nodes then
      break
    end
    notice(buds, nodes, first, shape.step * 2)
  end
  thicken(nodes, shape.trunk)
  local oldest = 1
  for _, node in ipairs(nodes) do
    oldest = math.max(oldest, node.age)
  end
  return {
    nodes = nodes,
    worlds = worlds,
    thread = M.find_thread(nodes, worlds[here or 1] or worlds[1]),
    shape = shape,
    oldest = oldest,
  }
end

return M
