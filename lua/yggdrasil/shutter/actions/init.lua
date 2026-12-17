-- The camera's iris that closes on one project and opens on the next. Pure math only: how far the
-- blades close, how deep each cell sits under them, how the light falls on them and when the flash
-- fires.
local ease = require("yggdrasil.motion.actions")

local M = {}

M.DURATION = require("yggdrasil.signpost.actions").DURATION

-- the blades meet, hold a beat while the new set is announced, then open with the flash
M.CLOSE_UNTIL = 0.30
M.OPEN_FROM = 0.64
-- the new set is dressed behind the closed blades, and its name shows until they open a little
M.COVERED = M.CLOSE_UNTIL
M.SIGN = { from = M.CLOSE_UNTIL, to = M.OPEN_FROM + 0.06 }
-- the flash fires as the blades open and fades within `length` of the travel, `peak` is how much
-- of the page it whitens at once
M.FLASH = { from = M.OPEN_FROM, length = 0.14, peak = 0.55 }

M.BLADES = 6
-- a cell is about twice as tall as it is wide, so rows count double to keep the iris round
M.ASPECT = 2
-- how far the blades turn while they close, in radians
M.TURN = math.pi / 3
-- the lit edge of a blade is the brightest shade, its depth sinks to 1
M.SHADES = 4
-- columns per band of light, counted from the blade's edge
M.BAND = 2

--- Returns how closed the iris is, 0 open and 1 shut.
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

--- Returns how far each blade's edge stands from the middle of the screen, in columns: far enough
--- to clear every corner when open, and past the middle when shut so not one cell shows through.
---@param width integer screen columns
---@param height integer screen rows
---@param cover number from 0 to 1
---@return number
function M.apothem(width, height, cover)
  local reach = math.sqrt((width / 2) ^ 2 + (height * M.ASPECT / 2) ^ 2)
  return reach * (1 - cover) - cover
end

--- Returns the angle every blade has turned to while closing.
---@param cover number from 0 to 1
---@return number radians
function M.turn(cover)
  return cover * M.TURN
end

--- Returns the direction each blade closes from, for one turn of the iris.
---@param turn number radians
---@return { [1]: number, [2]: number }[] cosine and sine per blade
function M.normals(turn)
  local normals = {}
  for blade = 0, M.BLADES - 1 do
    local angle = turn + blade * 2 * math.pi / M.BLADES
    normals[blade + 1] = { math.cos(angle), math.sin(angle) }
  end
  return normals
end

--- Returns how deep a cell sits under the blades, in columns, and which blade covers it: 0 or less
--- is open.
---@param x number columns from the middle of the screen
---@param y number rows from the middle of the screen
---@param apothem number from M.apothem
---@param normals table from M.normals
---@return number depth
---@return integer blade from 1 to BLADES
function M.depth(x, y, apothem, normals)
  local deepest, blade = -math.huge, 1
  for index, normal in ipairs(normals) do
    local reach = x * normal[1] + y * M.ASPECT * normal[2]
    if reach > deepest then
      deepest, blade = reach, index
    end
  end
  return deepest - apothem, blade
end

--- Returns the shade of a cell: 0 open, SHADES on a blade's lit edge, sinking to 1 under it, every
--- other blade a step darker so the six read apart.
---@param depth number from M.depth
---@param blade integer from M.depth
---@return integer
function M.shade(depth, blade)
  if depth <= 0 then
    return 0
  end
  local band = math.floor((depth - 1e-9) / M.BAND)
  return math.max(1, M.SHADES - band - (blade % 2))
end

--- Returns one row of the screen as runs of `{ columns, shade }`, read left to right.
---@param width integer screen columns
---@param height integer screen rows
---@param row integer from 0
---@param apothem number from M.apothem
---@param normals table from M.normals
---@return { [1]: integer, [2]: integer }[]
function M.row(width, height, row, apothem, normals)
  local runs = {}
  local y = row - (height - 1) / 2
  for col = 0, width - 1 do
    local shade = M.shade(M.depth(col - (width - 1) / 2, y, apothem, normals))
    local last = runs[#runs]
    if last and last[2] == shade then
      last[1] = last[1] + 1
    else
      runs[#runs + 1] = { 1, shade }
    end
  end
  return runs
end

--- Returns how bright the flash is, 0 before it fires and after it fades.
---@param raw number progress from 0 to 1
---@return number from 0 to FLASH.peak
function M.flash(raw)
  local into = (raw - M.FLASH.from) / M.FLASH.length
  if into < 0 or into > 1 then
    return 0
  end
  return M.FLASH.peak * (1 - into)
end

return M
