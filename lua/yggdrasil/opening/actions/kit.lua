-- What every scene of the opening is painted with: stable noise, color mixing, stars and lights.
-- Pure logic only.
local bit = require("bit")
local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")

local M = {}

--- A number from 0 to 1 that only depends on its two seeds.
---@param a number
---@param b number
---@return number
function M.noise(a, b)
  local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
  return x - math.floor(x)
end

--- Mixes two colors, t is held between 0 and 1.
---@param from integer
---@param to integer
---@param t number
---@return integer
function M.mix(from, to, t)
  t = t < 0 and 0 or t > 1 and 1 or t
  local r, g, b = math.floor(from / 65536), math.floor(from / 256) % 256, from % 256
  local tr, tg, tb = math.floor(to / 65536), math.floor(to / 256) % 256, to % 256
  return math.floor(r + (tr - r) * t) * 65536
    + math.floor(g + (tg - g) * t) * 256
    + math.floor(b + (tb - b) * t)
end

--- Lays a layer over the cells of a frame. It shares them with the dots behind it, unless it is solid
--- and hides them.
---@param cells table<integer, table> { dots, tone, light } per cell
---@param layer OpeningCanvas
---@param tone string
---@param light number
---@param solid? boolean
function M.lay(cells, layer, tone, light, solid)
  for cell, mask in pairs(layer.mask) do
    local under = not solid and cells[cell]
    local strength = light * (0.35 + 0.65 * layer.shade[cell])
    cells[cell] = { bit.bor(under and under[1] or 0, mask), tone, strength }
  end
end

--- Scatters the stars of the sky, always the same ones for a seed.
---@param scene table
---@param seed integer
function M.scatter_stars(scene, seed)
  local random = growth.random(seed + 3)
  scene.stars = {}
  for index = 1, math.floor(scene.columns * scene.water / 38) do
    scene.stars[index] = {
      cell = math.floor(random() * scene.water) * scene.columns
        + math.floor(random() * scene.columns),
      mask = random() < 0.5 and 1 or 16,
      beat = random() * 6.28,
    }
  end
end

--- Lays the stars, each twinkling on its own.
---@param cells table<integer, table>
---@param scene table
---@param elapsed number
function M.lay_stars(cells, scene, elapsed)
  for _, star in ipairs(scene.stars) do
    local twinkle = 0.55 + 0.25 * math.sin(elapsed / 700 + star.beat)
    cells[star.cell] = { star.mask, "star", twinkle }
  end
end

--- Fills a shape column by column, thinned by its own noise.
---@param layer OpeningCanvas
---@param from number dots
---@param to number dots
---@param top fun(x: integer): number where the shape starts, in dots from the top
---@param bottom number|fun(x: integer): number
---@param shade number|fun(x: integer, y: integer): number
---@param dense? number the share of its dots that are there, all by default
function M.fill(layer, from, to, top, bottom, shade, dense)
  for x = math.floor(from), math.floor(to) do
    local floor = type(bottom) == "function" and bottom(x) or bottom --[[@as number]]
    for y = math.floor(top(x)), math.floor(floor) do
      if not dense or M.noise(x, y) < dense then
        canvas.dot(layer, x, y, type(shade) == "function" and shade(x, y) or shade --[[@as number]])
      end
    end
  end
end

--- A point on the curve between two others, bent toward a third.
---@param from number[]
---@param bend number[]
---@param to number[]
---@param t number
---@return number x, number y
function M.curve(from, bend, to, t)
  local a, b, c = (1 - t) ^ 2, 2 * t * (1 - t), t * t
  return a * from[1] + b * bend[1] + c * to[1], a * from[2] + b * bend[2] + c * to[2]
end

--- Lays small lights, each one flickering on its own.
---@param cells table<integer, table>
---@param scene table
---@param lights { x: number, y: number, age: number }[]
---@param wake number the ones older than this are still out
---@param elapsed number
function M.lay_lanterns(cells, scene, lights, wake, elapsed)
  for _, light in ipairs(lights) do
    if light.age <= wake then
      local cell = math.floor(light.y / 4) * scene.columns + math.floor(light.x / 2)
      cells[cell] = { 54, "light", 0.8 + 0.2 * math.sin(elapsed / 500 + light.x) }
    end
  end
end

--- Joins the lights of a scene: every cell takes the strongest one.
---@param lights { tone: string, map: table<integer, number>, power: number }[]
---@return fun(cell: integer): number, string|nil
function M.brightest(lights)
  return function(cell)
    local best, tone = 0, nil
    for _, light in ipairs(lights) do
      local lit = (light.map[cell] or 0) * light.power
      if lit > best then
        best, tone = lit, light.tone
      end
    end
    return best, tone
  end
end

--- A light that falls over the scene, brightest at its center.
---@param scene table
---@param x number dots
---@param y number dots
---@param reach number dots
---@param tone string
---@param wide? number how many times wider than tall it falls
---@return { tone: string, map: table<integer, number>, power: number }
function M.light(scene, x, y, reach, tone, wide)
  local map = {}
  for line = 0, scene.water - 1 do
    for column = 0, scene.columns - 1 do
      local dx, dy = (column * 2 + 1 - x) / (wide or 1), line * 4 + 2 - y
      local lit = math.exp(-(dx * dx + dy * dy) / (reach * reach))
      if lit > 0.02 then
        map[line * scene.columns + column] = lit
      end
    end
  end
  return { tone = tone, map = map, power = 0 }
end

return M
