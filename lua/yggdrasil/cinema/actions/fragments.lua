-- Cut the frozen texture on the same Voronoi bisectors as the terminal glass.
local M = {}
local glass = require("yggdrasil.cinema.actions.glass")
local ffi = require("ffi")
local floor, ceil = math.floor, math.ceil

-- The frozen pose has a 256-entry RGBA palette followed by one byte per
-- pixel. Expand it once before the first frame. Commits never need it.
function M.expand(data, count)
  if not data or #data ~= 1024 + count then
    return
  end
  local palette = ffi.cast("const uint32_t *", data)
  local indices = ffi.cast("const uint8_t *", data) + 1024
  local pixels = ffi.new("uint32_t[?]", count)
  for i = 0, count - 1 do
    pixels[i] = palette[indices[i]]
  end
  return ffi.string(pixels, count * 4)
end

-- The boundary between two seeds is a straight line. At this scanline it limits
-- either the left or right end of the interval owned by the seed.
local function span(seeds, seed, row, width, x, y, cw, ch)
  local left, right = 0, width
  local height = (y + row + 0.5) * 2 / ch
  for _, other in ipairs(seeds) do
    local dx, dy = other.x - seed.x, other.y - seed.y
    local edge = dx * (seed.x + other.x) / 2 + dy * ((seed.y + other.y) / 2 - height)
    if dx > 0 then
      right = math.min(right, ceil(edge / dx * cw - x - 0.5))
    elseif dx < 0 then
      left = math.max(left, ceil(edge / dx * cw - x - 0.5))
    elseif edge < 0 then
      return
    end
    if right <= left then
      return
    end
  end
  return left, right
end

local function piece(seeds, seed, box)
  local part = { seed = seed, left = box.w, right = 0, spans = {} }
  for row = 0, box.h - 1 do
    local a, b = span(seeds, seed, row, box.w, box.x, box.y, box.cw, box.ch)
    if a then
      part.top = part.top or row
      part.bottom = row + 1
      part.left, part.right = math.min(part.left, a), math.max(part.right, b)
      part.spans[#part.spans + 1] = { row, a, b }
    end
  end
  if part.top then
    part.w, part.h = part.right - part.left, part.bottom - part.top
    part.x, part.y = box.x + part.left, box.y + part.top
    return part
  end
end

--- Pack each polygon once. Transparent pixels outside the mask belong to another shard.
function M.pack(seeds, box, raw)
  assert(#raw == box.w * box.h * 4)
  local parts = {}
  for _, seed in ipairs(seeds) do
    local part = piece(seeds, seed, box)
    if part then
      parts[#parts + 1] = part
    end
  end
  table.sort(parts, function(a, b)
    return a.h > b.h
  end)
  local width, x, y, height = box.w, 0, 0, 0
  for _, part in ipairs(parts) do
    if x + part.w > width then
      x, y = 0, height
    end
    part.u, part.v = x, y
    x, height = x + part.w, math.max(height, y + part.h)
  end
  local atlas = ffi.new("uint8_t[?]", width * height * 4)
  local pixels = ffi.cast("const uint8_t *", raw)
  for _, part in ipairs(parts) do
    for _, run in ipairs(part.spans) do
      local row, a, b = unpack(run)
      local dest = (part.v + row - part.top) * width + part.u + a - part.left
      ffi.copy(atlas + dest * 4, pixels + (row * box.w + a) * 4, (b - a) * 4)
    end
    part.spans = nil
  end
  return parts, ffi.string(atlas, width * height * 4), width, height
end

--- Follow the pane in terminal cells and clip the source when a fragment exits the viewport.
function M.position(part, seconds, view, shake_x, shake_y)
  local seed = part.seed
  local tx, ty = glass.flight(seed, seconds)(seed.x, seed.y)
  local x = part.x + (floor(tx - seed.x + 0.5) + shake_x) * view.cw
  local y = part.y + (floor((ty - seed.y) / 2 + 0.5) + shake_y) * view.ch
  local dx, dy = math.max(0, -x), math.max(0, -y)
  local w = math.min(part.w, view.w - x) - dx
  local h = math.min(part.h, view.h - y) - dy
  if w > 0 and h > 0 then
    return x + dx, y + dy, { part.u + dx, part.v + dy, w, h }
  end
end

return M
