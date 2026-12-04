-- The attaché case: packing items of different sizes into a grid of cells, walking it with hjkl,
-- scrolling it, and the wall joints it is drawn with. Pure logic only.
local M = {}

-- the step each direction takes, as { rows, columns }
local MOVES = {
  h = { 0, -1 },
  l = { 0, 1 },
  k = { -1, 0 },
  j = { 1, 0 },
}
M.MOVES = MOVES

-- the attaché case --------------------------------------------------------------------------

local function fits(cells, row, col, size, columns)
  if col + size.w - 1 > columns then
    return false
  end
  for r = row, row + size.h - 1 do
    for c = col, col + size.w - 1 do
      if cells[r] and cells[r][c] then
        return false
      end
    end
  end
  return true
end

local function place(cells, index, row, col, size)
  for r = row, row + size.h - 1 do
    cells[r] = cells[r] or {}
    for c = col, col + size.w - 1 do
      cells[r][c] = index
    end
  end
end

local function first_fit(cells, size, columns)
  local row = 1
  while true do
    for col = 1, columns do
      if fits(cells, row, col, size, columns) then
        return row, col
      end
    end
    row = row + 1
  end
end

--- Packs items into the cells of an attaché case: each takes its size (1x1 by default, wider or
--- taller for the important ones) at the first spot it fits, reading row by row.
---@param items { size?: { w: integer, h: integer } }[]
---@param columns integer
---@return { cells: table<integer, table<integer, integer>>, places: { row: integer, col: integer, w: integer, h: integer }[], rows: integer, columns: integer }
function M.pack(items, columns)
  local cells, places, rows = {}, {}, 0
  for index, item in ipairs(items) do
    local size = item.size or { w = 1, h = 1 }
    size = { w = math.min(size.w or 1, columns), h = size.h or 1 }
    local row, col = first_fit(cells, size, columns)
    place(cells, index, row, col, size)
    places[index] = { row = row, col = col, w = size.w, h = size.h }
    rows = math.max(rows, row + size.h - 1)
  end
  return { cells = cells, places = places, rows = rows, columns = columns }
end

-- the cells right next to an item on one side, in reading order
local function neighbors(spot, direction)
  local out = {}
  if direction == "h" or direction == "l" then
    local col = direction == "h" and spot.col - 1 or spot.col + spot.w
    for row = spot.row, spot.row + spot.h - 1 do
      table.insert(out, { row, col })
    end
  else
    local row = direction == "k" and spot.row - 1 or spot.row + spot.h
    for col = spot.col, spot.col + spot.w - 1 do
      table.insert(out, { row, col })
    end
  end
  return out
end

--- Moves through the case: to the nearest item on that side, stepping over empty cells.
---@param case table from M.pack
---@param index integer the item selected now
---@param direction string h, j, k or l
---@return integer|nil the next item, nil when the move leaves the case through that edge
function M.case_move(case, index, direction)
  local spot = case.places[index]
  local step = MOVES[direction]
  if not spot or not step then
    return nil
  end
  local starts = neighbors(spot, direction)
  for distance = 0, math.max(case.rows, case.columns) do
    for _, start in ipairs(starts) do
      local row, col = start[1] + step[1] * distance, start[2] + step[2] * distance
      if row < 1 or row > case.rows or col < 1 or col > case.columns then
        return nil
      end
      local found = (case.cells[row] or {})[col]
      if found and found ~= index then
        return found
      end
    end
  end
  return nil
end

--- How far the case scrolls so the whole selected item shows, moving as little as possible.
---@param spot { row: integer, h: integer }|nil the selected item's place
---@param visible integer cell rows that fit
---@param offset integer first cell row shown now, from 0
---@return integer
function M.case_scroll(spot, visible, offset)
  if not spot then
    return 0
  end
  local top, bottom = spot.row - 1, spot.row + spot.h - 2
  if top < offset then
    return top
  end
  if bottom >= offset + visible then
    return math.max(0, bottom - visible + 1)
  end
  return offset
end

-- the double line joints by which arms leave them: up, down, left, right
local JOINTS = {
  ["0000"] = " ",
  ["1100"] = "║",
  ["1000"] = "║",
  ["0100"] = "║",
  ["0011"] = "═",
  ["0010"] = "═",
  ["0001"] = "═",
  ["0101"] = "╔",
  ["0110"] = "╗",
  ["1001"] = "╚",
  ["1010"] = "╝",
  ["1101"] = "╠",
  ["1110"] = "╣",
  ["0111"] = "╦",
  ["1011"] = "╩",
  ["1111"] = "╬",
}

-- the thin line joints, with round outer corners
local THIN_JOINTS = {
  ["0000"] = " ",
  ["1100"] = "│",
  ["1000"] = "│",
  ["0100"] = "│",
  ["0011"] = "─",
  ["0010"] = "─",
  ["0001"] = "─",
  ["0101"] = "╭",
  ["0110"] = "╮",
  ["1001"] = "╰",
  ["1010"] = "╯",
  ["1101"] = "├",
  ["1110"] = "┤",
  ["0111"] = "┬",
  ["1011"] = "┴",
  ["1111"] = "┼",
}

--- The joint where walls meet, from the arms that leave it, in double lines or thin ones.
---@param up boolean
---@param down boolean
---@param left boolean
---@param right boolean
---@param thin? boolean thin lines with round outer corners
---@return string
function M.joint(up, down, left, right, thin)
  local function bit(on)
    return on and "1" or "0"
  end
  return (thin and THIN_JOINTS or JOINTS)[bit(up) .. bit(down) .. bit(left) .. bit(right)]
end

return M
