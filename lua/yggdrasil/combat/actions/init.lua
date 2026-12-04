-- The combat flourishes in pure logic: the reticle closing on a symbol, the laser's travel, which
-- seal a closed fold wears, what counts as a big undo and where a staged hunk's coin flies.
-- yggdrasil/combat draws them.
local M = {}

-- how far out the reticle starts, in cells on each side of the symbol
M.RETICLE_PAD = 4
-- how long each flourish takes
M.LOCKON_MS = 260
M.LOCKON_HOLD_MS = 420
M.PARRY_MS = require("yggdrasil.motion.actions").DURATIONS.settle
M.REWIND_MS = 360
M.REWIND_HOLD_MS = 260
M.PULSE_MS = 420
M.COIN_MS = 520
M.PICKUP_MS = 2600
-- an undo this many lines or longer rewinds on screen
M.BIG_UNDO = 4
-- an F12 that has not landed within this long is no longer waited on
M.ARM_MS = 3000

--- Where the reticle's box sits around a symbol at a point of its closing.
---@param word { row: integer, col: integer, width: integer } screen cell of the symbol, 0 based
---@param t number 0 to 1, eased
---@return { row: integer, col: integer, width: integer, height: integer }
function M.reticle_box(word, t)
  local pad = math.floor(M.RETICLE_PAD * (1 - math.max(0, math.min(1, t))) + 0.5)
  local tall = pad >= 2 and 1 or 0
  return {
    -- the border takes a cell on every side, the box itself covers the symbol plus the padding
    row = word.row - 1 - tall,
    col = word.col - 1 - pad,
    width = math.max(1, word.width + pad * 2),
    height = 1 + tall * 2,
  }
end

--- The symbol the cursor is on, or the next one on the line like <cword> picks.
---@param line string
---@param col integer the cursor's byte column, 0 based
---@return { start: integer, width: integer }|nil start is the 0 based byte column
function M.word_at(line, col)
  local from = 1
  while true do
    local first, last = line:find("[%w_]+", from)
    if not first then
      return nil
    end
    if last >= col + 1 then
      return { start = first - 1, width = vim.api.nvim_strwidth(line:sub(first, last)) }
    end
    from = last + 1
  end
end

--- The cells the four corners sit on around a reticle box: top left, top right, bottom right and
--- bottom left, just outside the box.
---@param box { row: integer, col: integer, width: integer, height: integer } from reticle_box
---@return { row: integer, col: integer }[]
function M.corner_cells(box)
  local bottom, right = box.row + box.height + 1, box.col + box.width + 1
  return {
    { row = box.row, col = box.col },
    { row = box.row, col = right },
    { row = bottom, col = right },
    { row = bottom, col = box.col },
  }
end

--- The column the laser's dot is at, sweeping in from the window's left edge to the symbol.
---@param from integer screen column where it starts
---@param to integer screen column of the symbol
---@param t number 0 to 1, eased
---@return integer
function M.laser_col(from, to, t)
  return math.floor(from + (to - from) * math.max(0, math.min(1, t)) + 0.5)
end

--- The seal a closed fold wears, the same one for the same line every time.
---@param seals string[]
---@param lnum integer the fold's first line
---@return string
function M.seal_for(seals, lnum)
  return seals[(lnum % #seals) + 1]
end

--- Whether an undo or redo changed enough lines to rewind on screen.
---@param first integer first changed line
---@param last integer last changed line
---@return boolean
function M.big_undo(first, last)
  return first > 0 and last >= first and last - first + 1 >= M.BIG_UNDO
end

--- Whether the last change walked back or forward through the undo tree instead of being typed.
---@param before { cur: integer, last: integer }|nil the undo tree's seq_cur and seq_last before
---@param after { cur: integer, last: integer } the same after the change
---@return boolean
function M.travelled(before, after)
  if not before then
    return false
  end
  -- typing always makes a new newest state, an undo or redo only moves between the ones there are
  return after.last == before.last and after.cur ~= before.cur
end

--- The lines a rewind has reached at a point of its sweep, from the bottom up like a tape.
---@param first integer
---@param last integer
---@param t number 0 to 1
---@return integer from the topmost line lit so far
function M.rewound_to(first, last, t)
  local span = last - first
  return last - math.floor(span * math.max(0, math.min(1, t)) + 0.5)
end

--- Where a coin is on its flight from the cursor to the rune counter, rising in an arc first.
---@param from { row: integer, col: integer }
---@param to { row: integer, col: integer }
---@param t number 0 to 1
---@return { row: integer, col: integer }
function M.coin_at(from, to, t)
  t = math.max(0, math.min(1, t))
  local lift = math.sin(math.pi * t) * 3
  return {
    row = math.floor(from.row + (to.row - from.row) * t - lift + 0.5),
    col = math.floor(from.col + (to.col - from.col) * t + 0.5),
  }
end

--- The row a pickup toast sits on as it slides up into place.
---@param bottom integer the row it rests on
---@param t number 0 to 1, eased
---@return integer
function M.toast_row(bottom, t)
  return bottom + math.floor((1 - math.max(0, math.min(1, t))) * 2 + 0.5)
end

return M
