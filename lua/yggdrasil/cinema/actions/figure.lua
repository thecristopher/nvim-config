-- Draws a boss in braille from its shapes in the lore's figures: every part is a path filled with a
-- pattern of dots and edged with light, laid over the parts before it. A figure stands 100 units tall
-- with its middle at 0, so it fits any screen. Pure logic only.
local bit = require("bit")
local canvas = require("yggdrasil.opening.actions.canvas")

local M = {}

---@class FigurePart
---@field path string M, L, H, V and Q commands, a closed shape unless it has a stroke
---@field tone string a key of the figure's colors
---@field fill? number share of its dots that show, from 0 to 1
---@field edge? number the light on its outline, none by default
---@field light? number the light on its dots
---@field stroke? number draws the path as a line this thick instead of filling it
---@field taper? number how thick that line ends, as thick as it began by default
---@field mirror? boolean draws it on the other side too
---@field sway? { x: number, y: number, turn: number, beat: number } turns around a point, in radians,
---once every beat ms

---@class Figure
---@field sprite? string
---@field layers? string
---@field spells? boolean
---@field effect? string
---@field parts FigurePart[]
---@field eyes? { x: number, y: number }[]
---@field colors table<string, { [1]: string, [2]: string, [3]: number }> two palette slots and the mix

---@class FigureSpot
---@field columns integer the screen
---@field lines integer
---@field x number the figure's middle, in dots
---@field y number its top, in dots
---@field scale number dots per unit

-- the order a growing share of dots lights up in, so a fill keeps an even pattern
local PATTERN = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
local BITS = { { 1, 8 }, { 2, 16 }, { 4, 32 }, { 64, 128 } }
local WHOLE = 255

local pieces_of = setmetatable({}, { __mode = "k" })

local function pieces(part)
  pieces_of[part] = pieces_of[part] or canvas.pieces(part.path)
  return pieces_of[part]
end

local function placer(part, spot, elapsed, flip)
  local sway = part.sway
  local turn = sway and sway.turn * math.sin(elapsed / sway.beat * 2 * math.pi) or 0
  local cos, sin = math.cos(turn), math.sin(turn)
  return function(point)
    local x, y = point[1], point[2]
    if sway then
      local dx, dy = x - sway.x, y - sway.y
      x, y = sway.x + dx * cos - dy * sin, sway.y + dx * sin + dy * cos
    end
    return { spot.x + x * flip * spot.scale, spot.y + y * spot.scale }
  end
end

-- where a row of dots enters and leaves the shape
local function crossings(shape, y)
  local out = {}
  for _, piece in ipairs(shape) do
    local ax, ay, bx, by = piece[1][1], piece[1][2], piece[2][1], piece[2][2]
    if (ay <= y) ~= (by <= y) then
      out[#out + 1] = ax + (y - ay) / (by - ay) * (bx - ax)
    end
  end
  table.sort(out)
  return out
end

local function span(layer, y, from, to, fill)
  local bits, order = BITS[y % 4 + 1], PATTERN[y % 4 + 1]
  local start = math.floor(y / 4) * layer.columns
  for x = math.max(0, math.ceil(from)), math.min(layer.columns * 2 - 1, math.floor(to)) do
    local cell, dot = start + math.floor(x / 2), bits[x % 2 + 1]
    layer.inside[cell] = bit.bor(layer.inside[cell] or 0, dot)
    if order[x % 4 + 1] < fill * 16 then
      layer.mask[cell] = bit.bor(layer.mask[cell] or 0, dot)
    end
  end
end

local function fill_shape(layer, shape, fill)
  local top, bottom = math.huge, -math.huge
  for _, piece in ipairs(shape) do
    top = math.min(top, piece[1][2], piece[2][2])
    bottom = math.max(bottom, piece[1][2], piece[2][2])
  end
  for y = math.max(0, math.ceil(top)), math.min(layer.lines * 4 - 1, math.floor(bottom)) do
    local at = crossings(shape, y + 0.01)
    for index = 1, #at - 1, 2 do
      span(layer, y, at[index], at[index + 1], fill)
    end
  end
end

local function draw_line(layer, shape, from, to)
  for index, piece in ipairs(shape) do
    local along = #shape > 1 and (index - 1) / (#shape - 1) or 0
    canvas.line(layer, piece[1], piece[2], from + (to - from) * along, 1)
  end
end

-- a part hides what stands behind it, also where its own pattern leaves a dot dark
local function lay(cells, mask, inside, tone, light)
  for cell, covered in pairs(inside) do
    local under = cells[cell]
    local dots = mask[cell] or 0
    local kept = under and bit.band(under[1], WHOLE - covered) or 0
    cells[cell] = {
      bit.bor(kept, dots),
      (dots > 0 or not under) and tone or under[2],
      (dots > 0 or not under) and light or under[3],
    }
  end
end

-- a row of dots only knows where it leaves a shape when the shape comes back to where it began
local function close_shape(shape)
  local first, last = shape[1][1], shape[#shape][2]
  if first[1] ~= last[1] or first[2] ~= last[2] then
    shape[#shape + 1] = { last, first }
  end
end

local function draw_part(cells, part, spot, elapsed, flip)
  local place, shape = placer(part, spot, elapsed, flip), {}
  for index, piece in ipairs(pieces(part)) do
    shape[index] = { place(piece[1]), place(piece[2]) }
  end
  if not part.stroke then
    close_shape(shape)
  end
  local light = part.light or 0.6
  if part.stroke then
    local line = canvas.new(spot.columns, spot.lines)
    local thick = part.stroke * spot.scale
    draw_line(line, shape, thick, (part.taper or part.stroke) * spot.scale)
    return lay(cells, line.mask, line.mask, part.tone, light)
  end
  local layer = { columns = spot.columns, lines = spot.lines, mask = {}, inside = {} }
  fill_shape(layer, shape, part.fill or 0.5)
  lay(cells, layer.mask, layer.inside, part.tone, light)
  if part.edge then
    local rim = canvas.new(spot.columns, spot.lines)
    draw_line(rim, shape, 0.5, 0.5)
    for cell, dots in pairs(rim.mask) do
      local under = cells[cell]
      cells[cell] = { bit.bor(under and under[1] or 0, dots), part.tone, part.edge }
    end
  end
end

--- The figure at a moment.
---@param figure Figure
---@param spot FigureSpot
---@param elapsed number ms, moves the parts that sway
---@return table<integer, table> cells { dots, tone, light } by cell, counted from 0
function M.draw(figure, spot, elapsed)
  local cells = {}
  for _, part in ipairs(figure.parts) do
    draw_part(cells, part, spot, elapsed, 1)
    if part.mirror then
      draw_part(cells, part, spot, elapsed, -1)
    end
  end
  for _, eye in ipairs(figure.eyes or {}) do
    local x, y = spot.x + eye.x * spot.scale, spot.y + eye.y * spot.scale
    local column, line = math.floor(x / 2), math.floor(y / 4)
    if column >= 0 and column < spot.columns and line >= 0 and line < spot.lines then
      cells[line * spot.columns + column] = { 54, "eye", 1 }
    end
  end
  return cells
end

return M
