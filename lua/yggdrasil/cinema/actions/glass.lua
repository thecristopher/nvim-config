-- The screen as a pane of glass: the shards it will break into, the cracks between them that every
-- blow opens a little more, and where each shard flies once it breaks. Rows count twice so distances
-- stay round. Pure logic only.
local bit = require("bit")
local growth = require("yggdrasil.opening.actions.growth")

local M = {}

local SHARDS = 46
local BITS = { { 1, 8 }, { 2, 16 }, { 4, 32 }, { 64, 128 } }
-- cells a shard falls in a second squared, doubled like every row
local GRAVITY = 150
local PUSH = 130

---@class GlassShard
---@field x number columns
---@field y number rows, doubled
---@field vx number
---@field vy number
---@field turn number radians a second

---@class Glass
---@field shards GlassShard[]
---@field shard_of table<integer, integer> the shard of every cell, counted from 0
---@field cracks table<integer, integer> the dots of the cracks by cell

local function throw(x, y, heart, random)
  local dx, dy = x - heart.x, y - heart.y
  local far = math.max(4, math.sqrt(dx * dx + dy * dy))
  local force = PUSH * (0.55 + random() * 0.7)
  return {
    x = x,
    y = y,
    vx = dx / far * force,
    vy = dy / far * force * 0.8 - 30 * random(),
    turn = (random() - 0.5) * 5,
  }
end

-- smaller shards where the last blow lands, larger ones toward the edges
local function scatter(columns, lines, heart, random)
  local shards, reach = {}, math.sqrt(columns * columns + lines * lines * 4) * 0.62
  for index = 1, SHARDS do
    local angle = index * 2.39996 + random() * 0.7
    local far = reach * (index / SHARDS) ^ 1.15 * (0.75 + random() * 0.35)
    shards[index] =
      throw(heart.x + math.cos(angle) * far, heart.y + math.sin(angle) * far, heart, random)
  end
  return shards
end

local function nearest(shards, x, y)
  local best, found = math.huge, 1
  for index = 1, #shards do
    local dx, dy = shards[index].x - x, shards[index].y - y
    local far = dx * dx + dy * dy
    if far < best then
      best, found = far, index
    end
  end
  return found
end

-- a dot is a crack when the next one, to the right or under it, belongs to another shard
local function find_cracks(columns, lines, owner)
  local cracks, wide = {}, columns * 2
  for y = 0, lines * 4 - 2 do
    for x = 0, wide - 2 do
      local mine = owner[y * wide + x]
      if mine ~= owner[y * wide + x + 1] or mine ~= owner[(y + 1) * wide + x] then
        local cell = math.floor(y / 4) * columns + math.floor(x / 2)
        cracks[cell] = bit.bor(cracks[cell] or 0, BITS[y % 4 + 1][x % 2 + 1])
      end
    end
  end
  return cracks
end

--- Cuts a pane into its shards.
---@param columns integer
---@param lines integer
---@param heart { x: number, y: number } where the last blow lands, rows doubled
---@param seed integer
---@return Glass
function M.cut(columns, lines, heart, seed)
  local shards = scatter(columns, lines, heart, growth.random(seed))
  local owner, wide = {}, columns * 2
  for y = 0, lines * 4 - 1 do
    for x = 0, wide - 1 do
      owner[y * wide + x] = nearest(shards, x / 2, y / 2)
    end
  end
  local shard_of = {}
  for cell = 0, columns * lines - 1 do
    shard_of[cell] = owner[(math.floor(cell / columns) * 4 + 1) * wide + (cell % columns) * 2]
  end
  return { shards = shards, shard_of = shard_of, cracks = find_cracks(columns, lines, owner) }
end

--- How strongly a cell's crack shows after the blows that landed.
---@param x number columns
---@param y number rows, doubled
---@param blows { x: number, y: number, reach: number }[] how far each one has cracked the glass
---@return number from 0 to 1
function M.cracked(x, y, blows)
  local shown = 0
  for _, blow in ipairs(blows) do
    local dx, dy = x - blow.x, y - blow.y
    local left = 1 - math.sqrt(dx * dx + dy * dy) / math.max(1, blow.reach)
    shown = math.max(shown, math.min(1, left * 3))
  end
  return shown
end

--- Where each shard is once the pane broke: a function from a cell's place to its new one.
---@param shard GlassShard
---@param seconds number since it broke
---@return fun(x: number, y: number): number, number
function M.flight(shard, seconds)
  local cos, sin = math.cos(shard.turn * seconds), math.sin(shard.turn * seconds)
  local cx = shard.x + shard.vx * seconds
  local cy = shard.y + shard.vy * seconds + GRAVITY * seconds * seconds / 2
  return function(x, y)
    local dx, dy = x - shard.x, y - shard.y
    return cx + dx * cos - dy * sin, cy + dx * sin + dy * cos
  end
end

return M
