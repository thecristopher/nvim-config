-- Paints screens made of colored cells: every pair of colors becomes a highlight group and only the
-- rows that changed are drawn again.
local M = {}

-- a colorscheme clears every group, so each painter paints its own again
local generation = 0
vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("yggdrasil_cells", { clear = true }),
  callback = function()
    generation = generation + 1
  end,
})

-- nvim never frees a group's name and stops at about twenty thousand for everything it paints, so
-- each owner numbers its own, the next painter there wears the same ones, and all of them share one
-- budget that leaves the rest of the editor its room
M.BUDGET = 12500
-- what an owner may always name, so one that comes when the budget is gone still reads
M.RESERVE = 1000
-- past this many a painter starts over from its first name and paints every row again
local FULL = 2000
-- and past this many borrowed colors too, or a long scene would drift away from its own
local BORROWED = 200

-- names made so far, by owner and in all
local made, total = {}, 0

---@class CellPainter
---@field owner string tells its groups from another painter's
---@field drawn table<integer, table> the chunks on screen by row, emptied to draw them all again
---@field groups table<integer, string>
---@field count integer
---@field near table<integer, string> pairs without a name of their own, by the closest one that has it
---@field borrowed integer how many pairs those are
---@field generation integer

local function undress(painter)
  painter.groups, painter.count, painter.drawn = {}, 0, {}
  painter.near, painter.borrowed = {}, 0
  painter.generation = generation
end

--- A painter with nothing on screen yet.
---@param owner string
---@return CellPainter
function M.painter(owner)
  local painter = { owner = owner }
  undress(painter)
  return painter
end

local function apart(one, other)
  local gap = 0
  for _ = 1, 3 do
    gap = gap + (one % 256 - other % 256) ^ 2
    one, other = math.floor(one / 256), math.floor(other / 256)
  end
  return gap
end

--- The group whose colors look the most like a pair, the back weighing more since it fills the cell.
---@param groups table<integer, string> names by pair, see pair_of
---@param pair integer
---@return string|nil
function M.nearest(groups, pair)
  local front, back = math.floor(pair / 16777216), pair % 16777216
  local best, closest = nil, math.huge
  for other, name in pairs(groups) do
    local gap = 3 * apart(back, other % 16777216)
    if gap < closest then
      gap = gap + apart(front, math.floor(other / 16777216))
    end
    if gap < closest then
      best, closest = name, gap
    end
  end
  return best
end

--- One number for a front and a back color.
---@param front integer
---@param back integer
---@return integer
function M.pair_of(front, back)
  return front * 16777216 + back
end

-- whether an owner may wear its next name: one it already made is free, a new one costs budget
local function may_name(owner, number)
  local own = made[owner] or 0
  if number <= own then
    return true
  end
  if total >= M.BUDGET and own >= M.RESERVE then
    return false
  end
  made[owner], total = number, total + 1
  return true
end

local function name_pair(painter, key, front, back)
  if not may_name(painter.owner, painter.count + 1) then
    local name = M.nearest(painter.groups, key)
    painter.near[key], painter.borrowed = name, painter.borrowed + 1
    return name
  end
  painter.count = painter.count + 1
  local name = ("YggTree%s%d"):format(painter.owner, painter.count)
  vim.api.nvim_set_hl(0, name, { fg = front, bg = back })
  painter.groups[key] = name
  return name
end

local function group_for(painter, front, back)
  local key = M.pair_of(front, back)
  return painter.groups[key] or painter.near[key] or name_pair(painter, key, front, back)
end

-- neighbors in the same colors share a chunk, and the row's own signature tells if it changed
local function chunks_of(painter, row)
  local chunks, text, last = {}, {}, nil
  for _, cell in ipairs(row) do
    -- a blank cell has no ink, so its front color never splits a chunk
    local name = group_for(painter, cell[1] == " " and cell[3] or cell[2], cell[3])
    if name ~= last and last then
      chunks[#chunks + 1] = { table.concat(text), last }
      text = {}
    end
    text[#text + 1] = cell[1]
    last = name
  end
  chunks[#chunks + 1] = { table.concat(text), last }
  return chunks
end

--- Readies a painter for its next screen. Call it before drawing the rows of one.
---@param painter CellPainter
function M.begin(painter)
  local worn = painter.count > FULL or painter.borrowed > BORROWED
  if painter.generation ~= generation or worn then
    undress(painter)
  end
end

--- Draws one row where it changed.
---@param painter CellPainter
---@param buf integer
---@param ns integer
---@param line integer counted from 1
---@param row table[] every cell as { glyph, front color, back color }
---@param at? { row: integer, col: integer } the top left corner, the buffer's own by default
function M.row(painter, buf, ns, line, row, at)
  local chunks = chunks_of(painter, row)
  if vim.deep_equal(chunks, painter.drawn[line]) then
    return
  end
  painter.drawn[line] = chunks
  vim.api.nvim_buf_set_extmark(buf, ns, (at and at.row or 0) + line - 1, 0, {
    id = line,
    virt_text = chunks,
    virt_text_win_col = at and at.col or 0,
    priority = 50,
  })
end

return M
