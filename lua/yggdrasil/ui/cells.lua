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

-- nvim never frees a group's name and stops at about twenty thousand, so each owner numbers its own
-- and the next painter there wears the same ones. Past this many a painter starts over from its first
-- name and paints every row again
local FULL = 3000

---@class CellPainter
---@field owner string tells its groups from another painter's
---@field drawn table<integer, table> the chunks on screen by row, emptied to draw them all again
---@field groups table<integer, string>
---@field count integer
---@field generation integer

local function undress(painter)
  painter.groups, painter.count, painter.drawn = {}, 0, {}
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

local function group_for(painter, front, back)
  local key = front * 16777216 + back
  local name = painter.groups[key]
  if not name then
    painter.count = painter.count + 1
    name = ("YggTree%s%d"):format(painter.owner, painter.count)
    vim.api.nvim_set_hl(0, name, { fg = front, bg = back })
    painter.groups[key] = name
  end
  return name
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
  if painter.generation ~= generation or painter.count > FULL then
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
