-- The crossing between worlds: rings of light close over one project and open on the next. Pure math
-- only: how far they close and which ring each run of cells belongs to.
local ease = require("yggdrasil.motion.actions")

local M = {}

M.DURATION = require("yggdrasil.signpost.actions").DURATION

-- the light meets, holds a beat while the next place is announced, then opens
M.CLOSE_UNTIL = 0.30
M.OPEN_FROM = 0.64
-- the next place loads behind the light, and its name shows until it opens a little
M.COVERED = M.CLOSE_UNTIL
M.SIGN = { from = M.CLOSE_UNTIL, to = M.OPEN_FROM + 0.06 }

-- the edge burns in the brightest shade, the heart of the crossing sinks to 1
M.SHADES = 4

-- every way to cross: its rings from the edge in, as { columns inside the edge, shade }, the palette
-- slot it burns in, how far it drifts across the screen and how much its edge flickers
M.KINDS = {
  portal = {
    color = "peach",
    rings = { { 0, 4 }, { 1, 2 }, { 3, 4 }, { 4, 1 }, { 7, 3 }, { 8, 1 } },
  },
  eclipse = { color = "mauve", rings = { { 0, 4 }, { 1, 3 }, { 2, 2 }, { 4, 1 } }, drift = 1 },
  disc = { color = "sky", rings = { { 0, 4 }, { 2, 1 }, { 5, 4 }, { 7, 1 }, { 10, 2 }, { 11, 1 } } },
  flame = { color = "red", rings = { { 0, 4 }, { 2, 3 }, { 4, 2 }, { 7, 1 } }, flicker = 2.5 },
}

--- The crossing a world plays, the plain portal when it names none or one nobody drew.
---@param name string|nil
---@return table
function M.kind(name)
  return M.KINDS[name] or M.KINDS.portal
end

--- Returns how closed the crossing is, 0 open and 1 shut.
---@param raw number progress from 0 to 1
---@return number
function M.cover(raw)
  if raw < M.CLOSE_UNTIL then
    return ease.ease("in_out_sine", raw / M.CLOSE_UNTIL)
  end
  if raw < M.OPEN_FROM then
    return 1
  end
  return 1 - ease.ease("in_cubic", (raw - M.OPEN_FROM) / (1 - M.OPEN_FROM))
end

-- where one ring crosses a row, nil when the row passes outside it
---@return integer|nil from, integer|nil to
local function chord(radius, dy, middle, width)
  if radius <= math.abs(dy) then
    return nil
  end
  local half = math.sqrt(radius * radius - dy * dy)
  return math.max(0, math.floor(middle - half + 0.5)),
    math.min(width, math.floor(middle + half + 0.5))
end

--- Returns one row of the screen as runs of `{ columns, shade }`, read left to right, 0 is open. The
--- work depends on the rings and not on the width, so an ultrawide terminal costs the same.
---@param kind table from M.kind
---@param width integer screen columns
---@param height integer screen rows
---@param row integer from 0
---@param raw number progress from 0 to 1
---@return { [1]: integer, [2]: integer }[]
function M.row(kind, width, height, row, raw)
  local cover = M.cover(raw)
  local dy = (row - (height - 1) / 2) * 2
  local middle = width / 2 + (kind.drift or 0) * (raw - 0.5) * width * (1 - cover)
  -- wide enough that every corner is under the light when it is shut
  local reach = math.sqrt((width / 2) ^ 2 + height * height) + 12
  local radius = cover * (reach + (kind.flicker or 0) * math.sin(row * 1.7 + raw * 60))
  local before, after = {}, {}
  local left, right, shade = 0, width, 0
  for _, ring in ipairs(kind.rings) do
    local from, to = chord(radius - ring[1], dy, middle, width)
    if not (from and to) then
      break
    end
    table.insert(before, { from - left, shade })
    table.insert(after, 1, { right - to, shade })
    left, right, shade = from, to, ring[2]
  end
  table.insert(before, { right - left, shade })
  vim.list_extend(before, after)
  return vim.tbl_filter(function(run)
    return run[1] > 0
  end, before)
end

return M
