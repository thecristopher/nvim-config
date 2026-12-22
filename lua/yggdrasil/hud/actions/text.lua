-- The HUD's text and chunk logic: fitting and wrapping text to a width, and composing rows of
-- colored chunks into buffer lines with highlight marks. Pure logic only.
local M = {}

--- Cuts text to a display width, marking the cut with an ellipsis.
---@param text string
---@param width integer
---@return string
function M.fit(text, width)
  if width <= 0 then
    return ""
  end
  if vim.api.nvim_strwidth(text) <= width then
    return text
  end
  return vim.fn.strcharpart(text, 0, width - 1) .. "…"
end

-- where a name may be cut: after a space, a slash, a dash, an underscore or a dot
local BREAK = "[%s/%-_%.]"

--- Cuts a name (a path, a branch, a title) only where it breaks, marking the cut with an ellipsis,
--- so "bugfix/elizabeth-portraits" becomes "bugfix/…" and never "bugfix/eliz…".
---@param text string
---@param width integer
---@return string|nil nil when not even its first piece fits
function M.fit_words(text, width)
  if vim.api.nvim_strwidth(text) <= width then
    return text
  end
  local best
  for index = 1, #text do
    if text:sub(index, index):match(BREAK) then
      local head = text:sub(1, index):gsub("%s+$", "")
      if head ~= "" and vim.api.nvim_strwidth(head) + 1 > width then
        break
      end
      best = head ~= "" and head or best
    end
  end
  return best and (best .. "…") or nil
end

--- Cuts a name at a break when it can, at the width only when one piece is wider than everything,
--- for names that must show something.
---@param text string
---@param width integer
---@return string
function M.fit_name(text, width)
  return M.fit_words(text, width) or M.fit(text, width)
end

--- The first of the forms that fits whole, longest first, like a date that shortens to the day.
--- A form left nil (one that does not apply) is skipped.
---@param forms (string|nil)[]
---@param width integer
---@return string|nil nil when none fits
function M.first_fit(forms, width)
  for index = 1, table.maxn(forms) do
    local form = forms[index]
    if form and form ~= "" and vim.api.nvim_strwidth(form) <= width then
      return form
    end
  end
  return nil
end

--- Wraps a sentence into at most a number of rows, nil when it cannot fit whole: a word wider than
--- the width or more rows than allowed.
---@param text string
---@param width integer
---@param rows integer
---@return string[]|nil
function M.wrap_whole(text, width, rows)
  for word in (text or ""):gmatch("%S+") do
    if vim.api.nvim_strwidth(word) > width then
      return nil
    end
  end
  local lines = M.wrap(text, width)
  return #lines <= rows and lines or nil
end

--- Wraps a description into at most a number of rows, ending the last one on a whole word with an
--- ellipsis when the rest does not fit.
---@param text string
---@param width integer
---@param rows integer
---@return string[]
function M.wrap_rows(text, width, rows)
  local lines = M.wrap(text, width)
  if #lines <= rows then
    return lines
  end
  local kept = vim.list_slice(lines, 1, rows)
  local words = vim.split(kept[rows], " ", { trimempty = true })
  while #words > 1 and vim.api.nvim_strwidth(table.concat(words, " ") .. "…") > width do
    table.remove(words)
  end
  kept[rows] = table.concat(words, " ") .. "…"
  return kept
end

--- Pads text with spaces to a display width, cutting it first when it is too long.
---@param text string
---@param width integer
---@return string
function M.pad(text, width)
  local fitted = M.fit(text, width)
  return fitted .. (" "):rep(math.max(0, width - vim.api.nvim_strwidth(fitted)))
end

--- Breaks text into lines no wider than width, at spaces when it can.
---@param text string
---@param width integer
---@return string[]
function M.wrap(text, width)
  local lines, current = {}, ""
  for word in (text or ""):gmatch("%S+") do
    local candidate = current == "" and word or current .. " " .. word
    if vim.api.nvim_strwidth(candidate) <= width then
      current = candidate
    else
      if current ~= "" then
        table.insert(lines, current)
      end
      current = M.fit(word, width)
    end
  end
  if current ~= "" then
    table.insert(lines, current)
  end
  return lines
end

--- Measures a row of { text, hl } chunks as the terminal draws it.
---@param chunks table[]
---@return integer
function M.width(chunks)
  local width = 0
  for _, chunk in ipairs(chunks) do
    width = width + vim.api.nvim_strwidth(chunk[1])
  end
  return width
end

--- Pads a row of chunks with blank space up to a width.
---@param chunks table[]
---@param width integer
---@return table[] chunks
function M.pad_chunks(chunks, width)
  local padded = vim.list_extend({}, chunks)
  local gap = width - M.width(chunks)
  if gap > 0 then
    table.insert(padded, { (" "):rep(gap) })
  end
  return padded
end

--- Cuts a row of chunks at a display width, so no frame after it is ever pushed out of place.
---@param chunks table[]
---@param width integer
---@return table[] chunks
function M.clip(chunks, width)
  local clipped, used = {}, 0
  for _, chunk in ipairs(chunks) do
    local room = width - used
    if room <= 0 then
      break
    end
    local size = vim.api.nvim_strwidth(chunk[1])
    if size > room then
      local cut = vim.tbl_extend("force", {}, chunk)
      -- blank space is simply shortened, only words get the ellipsis
      cut[1] = chunk[1]:match("^%s*$") and (" "):rep(room) or M.fit(chunk[1], room)
      table.insert(clipped, cut)
      break
    end
    table.insert(clipped, chunk)
    used = used + size
  end
  return clipped
end

--- Places two columns of rows side by side, the left one padded to its width.
---@param left table[] rows of chunks
---@param left_width integer
---@param right table[] rows of chunks
---@param gap integer columns between them
---@return table[] rows
function M.beside(left, left_width, right, gap)
  local rows = {}
  for index = 1, math.max(#left, #right) do
    local row = M.pad_chunks(left[index] or {}, left_width + gap)
    rows[index] = vim.list_extend(row, right[index] or {})
  end
  return rows
end

--- Shifts every row right by an indent.
---@param rows table[]
---@param indent integer
---@return table[]
function M.indent(rows, indent)
  return vim.tbl_map(function(row)
    return vim.list_extend({ { (" "):rep(indent) } }, row)
  end, rows)
end

-- the priority of a chunk's background, under its own group, so the hub can tell filled surfaces
M.BG_PRIORITY = 150

--- Turns rows of { text, hl } chunks into buffer lines, highlight marks and named spots.
--- A chunk may carry `bg`, a background group painted under its own, and `spot`, a name whose
--- position is recorded so the cursor and the floats land exactly where the layout put them.
---@param rows table[]
---@return string[] lines
---@return table[] marks as { row, start_byte, end_byte, hl, priority } with zero based rows
---@return table<string, { row: integer, col: integer }> spots in zero based display cells
---@return table[] hits what a click lands on, from the chunks that carry a `hit` with its `width`
function M.compose(rows)
  local lines, marks, spots, hits = {}, {}, {}, {}
  for index, chunks in ipairs(rows) do
    local line, col = "", 0
    for _, chunk in ipairs(chunks) do
      if chunk.spot then
        spots[chunk.spot] = { row = index - 1, col = col }
      end
      if chunk.hit then
        table.insert(hits, vim.tbl_extend("force", { row = index - 1, col = col }, chunk.hit))
      end
      if chunk[1] ~= "" then
        if chunk.bg then
          table.insert(marks, { index - 1, #line, #line + #chunk[1], chunk.bg, M.BG_PRIORITY })
        end
        if chunk[2] then
          table.insert(marks, { index - 1, #line, #line + #chunk[1], chunk[2], 200 })
        end
      end
      line = line .. chunk[1]
      col = col + vim.api.nvim_strwidth(chunk[1])
    end
    lines[index] = line
  end
  return lines, marks, spots, hits
end

--- What sits under a cell, nil on empty space.
---@param hits { row: integer, col: integer, width: integer }[]|nil
---@param row integer zero based
---@param col integer zero based display cell
---@return table|nil
function M.hit_at(hits, row, col)
  for _, hit in ipairs(hits or {}) do
    if hit.row == row and col >= hit.col and col < hit.col + hit.width then
      return hit
    end
  end
end

--- Centers a row of chunks inside a width.
---@param chunks table[]
---@param width integer
---@return table[] chunks
function M.center(chunks, width)
  local left = math.max(0, math.floor((width - M.width(chunks)) / 2))
  return vim.list_extend({ { (" "):rep(left) } }, chunks)
end

--- Adds blank rows above so a column sits in the middle of a taller one.
---@param rows table[]
---@param height integer rows of the taller column
---@return table[]
function M.middle(rows, height)
  local padded = {}
  for _ = 1, math.max(0, math.floor((height - #rows) / 2)) do
    table.insert(padded, {})
  end
  return vim.list_extend(padded, rows)
end

return M
