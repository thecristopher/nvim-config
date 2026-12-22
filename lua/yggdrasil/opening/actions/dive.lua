-- The way into a world: the view closes in on its disc until it fills the screen and sinks into the
-- night the next scene starts from. Pure logic only.
local bit = require("bit")
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")
local kit = require("yggdrasil.opening.actions.kit")
local mix = kit.mix

local M = {}

-- how many steps of light the disc wears, so a dive settles on few colors
local SHADES = 16
-- when the disc starts to sink into the night
local DUSK = 0.7
local DOTS = {
  { 0, 0, 1 },
  { 0, 1, 2 },
  { 0, 2, 4 },
  { 1, 0, 8 },
  { 1, 1, 16 },
  { 1, 2, 32 },
  { 0, 3, 64 },
  { 1, 3, 128 },
}

--- Where the view stands, in dots: how close, and where the disc is on screen and how wide.
---@param scene table a planted tree
---@param world { x: number, y: number, r: number }
---@param raw number progress from 0 to 1
---@return { zoom: number, x: number, y: number, r: number }
function M.camera(scene, world, raw)
  local near = ease.ease("in_out_sine", raw)
  local middle, half = scene.columns, scene.lines * 2
  -- enough for the disc to reach past every corner
  local full = math.sqrt(middle * middle + half * half) * 1.1 / world.r
  local zoom = math.max(1, full) ^ near
  return {
    zoom = zoom,
    x = world.x + (middle - world.x) * near,
    y = world.y + (half - world.y) * near,
    r = world.r * zoom,
  }
end

-- the dots of a cell the disc covers
local function covered(camera, line, column)
  local mask = 0
  for _, dot in ipairs(DOTS) do
    local x, y = column * 2 + dot[1] - camera.x, line * 4 + dot[2] - camera.y
    if x * x + y * y <= camera.r * camera.r then
      mask = bit.bor(mask, dot[3])
    end
  end
  return mask
end

--- The same rows seen from a moment of the dive.
---@param rows table[][] from compose in yggdrasil/opening/actions
---@param scene table a planted tree
---@param raw number progress from 0 to 1
---@param colors table<string, integer>
---@return table[][]
function M.through(rows, scene, raw, colors)
  local world = scene.tree.worlds[scene.here]
  local camera = M.camera(scene, world, raw)
  local tone = colors["world" .. scene.here]
  local sunk = math.max(0, (raw - DUSK) / (1 - DUSK))
  local solid = math.min(1, raw * 4)
  local blank = { " ", colors.night, colors.night }
  local out = {}

  local function behind(line, column)
    local x = world.x + (column * 2 + 1 - camera.x) / camera.zoom
    local y = world.y + (line * 4 + 2 - camera.y) / camera.zoom
    local row = rows[math.floor(y / 4) + 1]
    return row and row[math.floor(x / 2) + 1] or blank
  end

  -- bright at the rim and deeper inside, like the discs on the tree
  local function light(line, column)
    local x, y = column * 2 + 1 - camera.x, line * 4 + 2 - camera.y
    local far = math.min(1, math.sqrt(x * x + y * y) / camera.r)
    local shade = (0.4 + 0.6 * far ^ 3) * (1 - sunk)
    return mix(colors.night, tone, math.floor(shade * SHADES + 0.5) / SHADES)
  end

  for line = 0, scene.lines - 1 do
    local row = {}
    for column = 0, scene.columns - 1 do
      local cell, mask = behind(line, column), covered(camera, line, column)
      if mask == 255 then
        local lit = light(line, column)
        cell = { cell[1], mix(cell[2], lit, solid), mix(cell[3], lit, solid) }
      elseif mask > 0 then
        cell = { canvas.GLYPHS[mask], mix(cell[2], light(line, column), solid), cell[3] }
      end
      row[column + 1] = cell
    end
    out[line + 1] = row
  end
  return out
end

return M
