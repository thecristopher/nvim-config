-- A braille canvas: every terminal cell holds 2 by 4 dots. Also reads the small SVG paths the
-- name is carved with, so the letters can be drawn in dots. Pure logic only.
local bit = require("bit")
local M = {}

local BITS = { { 1, 8 }, { 2, 16 }, { 4, 32 }, { 64, 128 } }
local GLYPHS = {}
for mask = 0, 255 do
  GLYPHS[mask] = mask == 0 and " " or vim.fn.nr2char(0x2800 + mask)
end
M.GLYPHS = GLYPHS

---@class OpeningCanvas
---@field columns integer
---@field lines integer
---@field mask table<integer, integer> dots per cell, counted from 0
---@field shade table<integer, number> the light on the last dots of a cell, 0 to 1

---@param columns integer
---@param lines integer
---@return OpeningCanvas
function M.new(columns, lines)
  return { columns = columns, lines = lines, mask = {}, shade = {} }
end

--- Lights one dot, anything outside the canvas is ignored.
---@param canvas OpeningCanvas
---@param x number dots from the left
---@param y number dots from the top
---@param shade number
function M.dot(canvas, x, y, shade)
  x, y = math.floor(x), math.floor(y)
  if x < 0 or y < 0 or x >= canvas.columns * 2 or y >= canvas.lines * 4 then
    return
  end
  local cell = math.floor(y / 4) * canvas.columns + math.floor(x / 2)
  canvas.mask[cell] = bit.bor(canvas.mask[cell] or 0, BITS[y % 4 + 1][x % 2 + 1])
  canvas.shade[cell] = canvas.shade[cell] and canvas.shade[cell] * 0.7 + shade * 0.3 or shade
end

--- Draws a line of dots as thick as asked.
---@param canvas OpeningCanvas
---@param from number[] x and y
---@param to number[] x and y
---@param radius number
---@param shade number
function M.line(canvas, from, to, radius, shade)
  local steps =
    math.max(1, math.ceil(math.max(math.abs(to[1] - from[1]), math.abs(to[2] - from[2])) * 2))
  local reach = math.floor(radius)
  for step = 0, steps do
    local x = from[1] + (to[1] - from[1]) * step / steps
    local y = from[2] + (to[2] - from[2]) * step / steps
    for dy = -reach, reach do
      for dx = -reach, reach do
        if dx * dx + dy * dy <= radius * radius then
          M.dot(canvas, x + dx, y + dy, shade)
        end
      end
    end
  end
end

--- Reads a path of M, L, H, V and Q commands in absolute coordinates into straight pieces.
---@param path string
---@return number[][][] pieces each one from a point to the next
function M.pieces(path)
  local out, here = {}, { 0, 0 }
  local function to(x, y)
    out[#out + 1] = { here, { x, y } }
    here = { x, y }
  end
  local draw = {
    M = function(n)
      here = { n[1], n[2] }
      for index = 3, #n, 2 do
        to(n[index], n[index + 1])
      end
    end,
    L = function(n)
      for index = 1, #n, 2 do
        to(n[index], n[index + 1])
      end
    end,
    H = function(n)
      to(n[1], here[2])
    end,
    V = function(n)
      to(here[1], n[1])
    end,
    Q = function(n)
      local from = here
      for step = 1, 6 do
        local t = step / 6
        local a, b, c = (1 - t) ^ 2, 2 * t * (1 - t), t * t
        to(a * from[1] + b * n[1] + c * n[3], a * from[2] + b * n[2] + c * n[4])
      end
    end,
  }
  for command, rest in path:gmatch("([MLHVQ])([^MLHVQ]*)") do
    local numbers = {}
    for number in rest:gmatch("-?[%d%.]+") do
      numbers[#numbers + 1] = tonumber(number)
    end
    draw[command](numbers)
  end
  return out
end

return M
