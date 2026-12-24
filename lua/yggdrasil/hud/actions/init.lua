-- The HUD's pure logic: moving through a grid of slots, cycling tabs, scrolling, portraits, floats
-- and the small rules the HUD follows. Text and chunks, highlight looks and the attaché case live in
-- their siblings and are reachable from here too, so every caller keeps one require.
local M = {}

for _, part in ipairs({ "text", "looks", "case" }) do
  for name, value in pairs(require("yggdrasil.hud.actions." .. part)) do
    M[name] = value
  end
end

--- Moves the cursor through a grid of count slots laid out columns wide.
---@param index integer current slot, 1 based
---@param count integer slots in the grid
---@param columns integer slots per row
---@param direction string h, j, k or l
---@return integer|nil next slot, nil when the move leaves the grid through that edge
function M.grid_move(index, count, columns, direction)
  if count == 0 then
    return nil
  end
  local step = M.MOVES[direction]
  local row, col = math.floor((index - 1) / columns), (index - 1) % columns
  local next_row, next_col = row + step[1], col + step[2]
  if next_col < 0 or next_col >= columns or next_row < 0 then
    return nil
  end
  local next_index = next_row * columns + next_col + 1
  if next_index > count then
    -- moving down into a short last row lands on its last slot instead of falling off
    if step[1] > 0 and next_row * columns < count then
      return count
    end
    return nil
  end
  return next_index
end

--- The run of tabs that fits a row, always holding the open one: it grows toward both ends in
--- turn while the next tab still fits, so the open tab stays near the middle.
---@param widths integer[] the cells each tab takes, its gap included
---@param open integer the open tab
---@param room integer cells the row has
---@return integer first, integer last
function M.visible_tabs(widths, open, room)
  local first, last = open, open
  local used = widths[open] or 0
  local grew = true
  while grew do
    grew = false
    if widths[last + 1] and used + widths[last + 1] <= room then
      last = last + 1
      used = used + widths[last]
      grew = true
    end
    if widths[first - 1] and used + widths[first - 1] <= room then
      first = first - 1
      used = used + widths[first]
      grew = true
    end
  end
  return first, last
end

--- Cycles through n entries, wrapping at both ends.
---@param index integer 1 based
---@param count integer
---@param step integer 1 forward, -1 back
---@return integer
function M.cycle(index, count, step)
  if count == 0 then
    return 1
  end
  return (index - 1 + step) % count + 1
end

--- Keeps the cursor's row inside the visible rows, moving the window as little as possible.
---@param cursor_row integer zero based grid row of the cursor
---@param visible integer grid rows that fit
---@param offset integer first grid row shown now
---@return integer new offset
function M.scroll(cursor_row, visible, offset)
  if cursor_row < offset then
    return cursor_row
  end
  if cursor_row >= offset + visible then
    return cursor_row - visible + 1
  end
  return offset
end

-- portraits are shaped 276:336 and half blocks draw two pixels per cell, so a cell box this ratio fits them
M.PORTRAIT_RATIO = 46 / 28
-- figures are whole phone photos, shaped 331:593, so their box is much narrower for its height
M.FIGURE_RATIO = 331 / 593 * 2

--- Sizes the portrait as tall as the room allows while keeping its shape.
---@param max_width integer cells available across
---@param max_height integer rows available
---@param min_height integer below this the portrait is left out
---@param ratio number|nil cells across per row, PORTRAIT_RATIO by default
---@return { width: integer, height: integer }|nil
function M.portrait_fit(max_width, max_height, min_height, ratio)
  ratio = ratio or M.PORTRAIT_RATIO
  local height = math.min(max_height, math.floor(max_width / ratio))
  if height < min_height then
    return nil
  end
  return { width = math.floor(height * ratio + 0.5), height = height }
end

--- Every look a region wears, its own portrait and figure first, then its other `looks`.
---@param region table a region, with its portrait, figure and looks
---@return { portrait?: string, figure?: string }[]
function M.looks(region)
  local out = { region }
  for _, look in ipairs(region.looks or {}) do
    table.insert(out, look)
  end
  return out
end

--- The hub keys offered now: every key without an `available` check, and those whose check says yes.
---@param keys table[]
---@return table[]
function M.offered(keys)
  return vim.tbl_filter(function(key)
    return not key.available or key.available()
  end, keys)
end

--- Whether a region has more than one photo to choose from.
---@param region table
---@return boolean
function M.has_other_looks(region)
  return #M.looks(region) > 1
end

--- Picks the look a region wears: the one picked for it, or one a day in turn, its own first.
---@param region table a region, with its portrait, figure and looks
---@param day integer|nil day of the year, the region's own look when nil and nothing was picked
---@param pick integer|nil the look picked for the region, a position in `looks`
---@return { portrait?: string, figure?: string }
function M.look_of(region, day, pick)
  local looks = M.looks(region)
  if pick and looks[pick] then
    return looks[pick]
  end
  if not day then
    return region
  end
  return looks[day % #looks + 1]
end

--- Names a region in the store of picked looks, so two franchises never share a pick.
---@param franchise string
---@param region string
---@return string
function M.look_key(franchise, region)
  return franchise .. "/" .. region
end

--- Picks the image a view draws for a region: its whole figure when the view shows one and the
--- look has it, its portrait otherwise.
---@param region { portrait?: string, figure?: string, looks?: table[] }
---@param shows_figures boolean
---@param day integer|nil day of the year
---@param pick integer|nil the look picked for the region
---@return string|nil file, boolean figure
function M.image_for(region, shows_figures, day, pick)
  local look = M.look_of(region, day, pick)
  if shows_figures and look.figure then
    return look.figure, true
  end
  return look.portrait, false
end

--- Picks the converted copies of an image that are older than the image itself.
---@param source_mtime integer seconds the image was last written
---@param copies { file: string, mtime: integer|nil }[] mtime nil when the copy does not exist yet
---@return string[] files to throw away
function M.stale_copies(source_mtime, copies)
  local stale = {}
  for _, copy in ipairs(copies) do
    if copy.mtime and copy.mtime < source_mtime then
      table.insert(stale, copy.file)
    end
  end
  return stale
end

--- Joins key hints into one line, leaving out whole hints from the end until it fits.
---@param hints string[] most important first
---@param width integer cells available
---@return string
function M.fit_hints(hints, width)
  local shown = vim.list_slice(hints)
  while #shown > 0 and vim.api.nvim_strwidth(table.concat(shown, "   ")) > width do
    table.remove(shown)
  end
  return table.concat(shown, "   ")
end

--- The hints that fit as chunks: each key in the key's color and its label dim, so the eye finds the
--- keys at a glance. A hint is "key label", the key being its first word.
---@param hints string[] most important first, like { "K Check", "⇥ Tabs" }
---@param width integer display cells
---@param key_hl string
---@param label_hl string
---@return table[] chunks
function M.hint_chunks(hints, width, key_hl, label_hl)
  local text = M.fit_hints(hints, width)
  local chunks = {}
  for index, hint in ipairs(vim.split(text, "   ", { plain = true, trimempty = true })) do
    if index > 1 then
      table.insert(chunks, { "   ", label_hl })
    end
    local key, label = hint:match("^(%S+)%s+(.*)$")
    if key then
      table.insert(chunks, { key, key_hl })
      table.insert(chunks, { " " .. label, label_hl })
    else
      table.insert(chunks, { hint, label_hl })
    end
  end
  return chunks
end

--- Picks the plan that draws the biggest portrait, the earliest one when two tie.
---@param plans table[] at least one, each with an optional portrait { width, height }
---@return table
function M.biggest_portrait(plans)
  local best, best_height = plans[1], -1
  for _, plan in ipairs(plans) do
    local height = plan.portrait and plan.portrait.height or 0
    if height > best_height then
      best, best_height = plan, height
    end
  end
  return best
end

--- Clamps a number between two bounds.
---@param value number
---@param low number
---@param high number
---@return number
function M.clamp(value, low, high)
  return math.max(low, math.min(high, value))
end

--- Returns the byte column where a display column starts inside a line.
---@param line string
---@param display_col integer zero based
---@return integer zero based byte column
function M.byte_col(line, display_col)
  local width, starts = 0, vim.str_utf_pos(line)
  for index, start in ipairs(starts) do
    if width >= display_col then
      return start - 1
    end
    local stop = (starts[index + 1] or #line + 1) - 1
    width = width + vim.api.nvim_strwidth(line:sub(start, stop))
  end
  return #line
end

--- Tells whether the HUD should move to the window just entered, like the zoom float or a split of it.
---@param hud_win integer window the HUD is laid out for
---@param hud_buf integer the HUD buffer
---@param win integer window just entered
---@param buf integer buffer that window shows
---@return boolean
function M.follows(hud_win, hud_buf, win, buf)
  return buf == hud_buf and win ~= hud_win
end

--- Picks the window the HUD lives in among those showing its buffer: the one with the cursor, then
--- the one it was in, then any, so a split that moves on or a closed zoom hands it back.
---@param current integer window with the cursor
---@param last integer window the HUD was laid out for
---@param showing integer[] windows showing the HUD buffer
---@return integer|nil win (nil when no window shows it anymore)
function M.hud_window(current, last, showing)
  if vim.tbl_contains(showing, current) then
    return current
  end
  if vim.tbl_contains(showing, last) then
    return last
  end
  return showing[1]
end

--- Where the HUD opens: the tab and slots it was left on, unless the franchise changed since,
--- since the other world's tabs would not line up.
---@param last { style: string, tab: integer, cursor: table }|nil
---@param style string the skin's dashboard view now
---@return integer tab
---@return { items: integer, chest: integer, quest: integer } cursor
function M.resume_place(last, style)
  if not last or last.style ~= style then
    return 1, { items = 1, chest = 1, quest = 1 }
  end
  return last.tab, vim.deepcopy(last.cursor)
end

---Every key the HUD answers directly: each hub key plus the digits that open the chest's projects.
---@param hub_keys { key: string }[] the list from yggdrasil.hud.keys
---@return string[]
function M.direct_keys(hub_keys)
  local out = {}
  for _, entry in ipairs(hub_keys) do
    table.insert(out, entry.key)
  end
  for digit = 1, 9 do
    table.insert(out, tostring(digit))
  end
  return out
end

---The sounds an item tries when used, in order: its own, then the HUD's use and select sounds.
---@param item { sound?: string }
---@return string[]
function M.use_sounds(item)
  local sounds = { "hud_use", "hud_select" }
  if item.sound then
    table.insert(sounds, 1, item.sound)
  end
  return sounds
end

--- Whether something fetched at a moment is old enough to fetch again.
---@param fetched_at integer|nil milliseconds, nil when it was never fetched
---@param now integer milliseconds
---@param ttl integer milliseconds it stays fresh
---@return boolean
function M.stale(fetched_at, now, ttl)
  return fetched_at == nil or now - fetched_at >= ttl
end

--- Reads one line of `git for-each-ref` with the branch, its last commit and `%(ahead-behind:HEAD)`.
---@param line string like "feature/x\t3 days ago\t2 5", the counts are missing on older git
---@return { branch: string, when: string, ahead: integer|nil }|nil
function M.parse_branch(line)
  local branch, when, counts = line:match("^(.-)\t([^\t]*)\t?(.*)$")
  if not branch or branch == "" then
    return nil
  end
  local ahead = tonumber((counts or ""):match("^(%d+)"))
  return { branch = branch, when = when, ahead = ahead }
end

--- The last file touched inside a project, the newest of the recent files under its root. Outside a
--- project, or when none of them lives there, the newest one anywhere.
---@param oldfiles string[] newest first, like v:oldfiles
---@param root string|nil the project's root
---@return string|nil
function M.last_in(oldfiles, root)
  if root then
    local prefix = root:gsub("/$", "") .. "/"
    for _, path in ipairs(oldfiles) do
      if path:sub(1, #prefix) == prefix then
        return path
      end
    end
  end
  return oldfiles[1]
end

-- the description types itself in when the selection lands, quick enough to never be waited on
M.TYPING = { per_char = 18, max = 400 }

--- How long a description of this many characters takes to type itself in.
---@param length integer characters
---@return integer milliseconds
function M.typing_ms(length)
  return math.min(M.TYPING.max, math.max(0, length) * M.TYPING.per_char)
end

--- Keeps the first count characters of the wrapped lines and blanks the rest, so every line keeps
--- its width and centered text never shifts while it types in.
---@param lines string[]
---@param count integer|nil characters shown so far, nil shows them all
---@return string[]
function M.reveal(lines, count)
  if count == nil then
    return lines
  end
  local out, left = {}, count
  for index, line in ipairs(lines) do
    local chars = vim.fn.strchars(line)
    if left >= chars then
      out[index] = line
    else
      local shown = vim.fn.strcharpart(line, 0, math.max(0, left))
      out[index] = shown .. (" "):rep(vim.api.nvim_strwidth(line) - vim.api.nvim_strwidth(shown))
    end
    left = left - chars
  end
  return out
end

--- Puts a caret right after the characters typed so far, over the blank the reveal left there, the
--- way a typewriter's carriage sits after the last letter it struck.
---@param lines string[] the wrapped text
---@param count integer|nil characters shown so far, nil when the whole text is out
---@param caret string one cell wide
---@return string[] the revealed lines with the caret
function M.typed_with_caret(lines, count, caret)
  local revealed = M.reveal(lines, count)
  if count == nil then
    return revealed
  end
  local left = count
  for index, line in ipairs(lines) do
    local chars = vim.fn.strchars(line)
    if left < chars then
      local shown = revealed[index]
      revealed[index] = vim.fn.strcharpart(shown, 0, left)
        .. caret
        .. vim.fn.strcharpart(shown, left + 1)
      return revealed
    end
    left = left - chars
  end
  return revealed
end

--- Lays a row out with a note pinned to its right edge, like the runes held at the top of the
--- screen. The note stays out when the row leaves it no room.
---@param chunks table[] the row, already laid out from the left
---@param note table[] chunks for the right edge
---@param width integer
---@return table[] chunks
function M.corner(chunks, note, width)
  local used, size = M.width(chunks), M.width(note)
  if size == 0 or used + size + 2 > width then
    return chunks
  end
  local row = M.pad_chunks(chunks, width - size)
  return vim.list_extend(row, note)
end

--- Says how long ago something happened, in the words a person would use.
---@param seconds integer
---@return string
function M.ago(seconds)
  local units = {
    { 86400, "day" },
    { 3600, "hour" },
    { 60, "minute" },
  }
  for _, unit in ipairs(units) do
    local count = math.floor(seconds / unit[1])
    if count >= 1 then
      return ("%d %s%s ago"):format(count, unit[2], count == 1 and "" or "s")
    end
  end
  return "just now"
end

--- Names files so two with the same name never look alike: the bare name when it is the only one,
--- the parent folder with it when another shares it.
---@param paths string[]
---@return string[] labels in the same order
function M.file_labels(paths)
  local seen = {}
  for _, path in ipairs(paths) do
    local name = vim.fs.basename(path)
    seen[name] = (seen[name] or 0) + 1
  end
  return vim.tbl_map(function(path)
    local name = vim.fs.basename(path)
    if seen[name] < 2 then
      return name
    end
    return vim.fs.basename(vim.fs.dirname(path)) .. "/" .. name
  end, paths)
end

--- Tells whether every label and value fits whole in two columns of this width.
---@param pairs { [1]: string, [2]: string }[]
---@param width integer
---@return boolean
function M.stat_rows_fit(pairs, width)
  local half = math.floor((width - 2) / 2)
  for _, pair in ipairs(pairs) do
    if vim.api.nvim_strwidth(pair[1]) + 1 + vim.api.nvim_strwidth(pair[2]) > half then
      return false
    end
  end
  return true
end

--- Two columns of label and value pairs, like the attributes on an equipment screen.
---@param pairs { [1]: string, [2]: string }[] in reading order, filled down the left column first
---@param width integer
---@return table[] rows of chunks
function M.stat_rows(pairs, width)
  local half = math.floor((width - 2) / 2)
  local rows = math.ceil(#pairs / 2)
  local out = {}
  local function cell(pair)
    if not pair then
      return {}
    end
    local value = M.fit(pair[2], math.max(1, half - 2))
    local label = M.fit(pair[1], math.max(1, half - vim.api.nvim_strwidth(value) - 1))
    local gap = math.max(1, half - vim.api.nvim_strwidth(label) - vim.api.nvim_strwidth(value))
    return {
      { label, "YggHudDim" },
      { (" "):rep(gap) },
      { value, "YggHudName" },
    }
  end
  for row = 1, rows do
    local left = M.pad_chunks(cell(pairs[row]), half + 2)
    out[row] = vim.list_extend(left, cell(pairs[row + rows]))
  end
  return out
end

--- Splits a run of frame characters so a glint lights the cells around one spot of it.
---@param text string the frame run, one character per cell
---@param hl string its resting group
---@param at integer|nil the glint's cell inside the run, from 0, nil when no glint passes
---@param glint_hl string
---@return table[] chunks
function M.glint_run(text, hl, at, glint_hl)
  local length = vim.fn.strchars(text)
  if not at or at < 0 or at >= length then
    return { { text, hl } }
  end
  local from, to = math.max(0, at - 1), math.min(length, at + 2)
  return {
    { vim.fn.strcharpart(text, 0, from), hl },
    { vim.fn.strcharpart(text, from, to - from), glint_hl },
    { vim.fn.strcharpart(text, to), hl },
  }
end

--- Where a float opens beside the selection: to its right past the slot, to its left when the right
--- has no room, in the middle of the screen when nothing is selected.
---@param at { row: integer, col: integer }|nil the selection's screen cell
---@param size { width: integer, height: integer } the float with its border
---@param screen { columns: integer, lines: integer, gap: integer } gap is how far past the cursor the slot ends
---@return { row: integer, col: integer }
function M.float_beside(at, size, screen)
  local middle = {
    row = math.max(0, math.floor((screen.lines - size.height) / 2) - 1),
    col = math.max(0, math.floor((screen.columns - size.width) / 2)),
  }
  if not at then
    return middle
  end
  local row = M.clamp(at.row - 1, 0, math.max(0, screen.lines - size.height - 2))
  local right = at.col + screen.gap
  if right + size.width <= screen.columns then
    return { row = row, col = right }
  end
  local left = at.col - size.width - 3
  if left >= 0 then
    return { row = row, col = left }
  end
  return middle
end

--- Breaks text into pages for a reader: long lines wrapped at the width, a page as tall as height.
---@param lines string[]
---@param width integer
---@param height integer
---@return string[][] pages (at least one)
function M.pages(lines, width, height)
  local wrapped = {}
  for _, line in ipairs(lines) do
    local expanded = line:gsub("\t", "  ")
    if vim.api.nvim_strwidth(expanded) <= width then
      table.insert(wrapped, " " .. expanded)
    else
      for _, piece in ipairs(M.wrap(expanded, width)) do
        table.insert(wrapped, " " .. piece)
      end
    end
  end
  local pages = {}
  for first = 1, math.max(1, #wrapped), height do
    table.insert(pages, vim.list_slice(wrapped, first, first + height - 1))
  end
  return pages
end

--- How many cells of a bar are filled for a song this far along.
---@param elapsed number|nil seconds
---@param duration number|nil seconds
---@param width integer cells
---@return integer|nil nil when the song says nothing of its length
function M.bar_fill(elapsed, duration, width)
  if not elapsed or not duration or duration <= 0 then
    return nil
  end
  return math.floor(math.min(elapsed / duration, 1) * width + 0.5)
end

--- Reads the health of the open buffers from their diagnostics.
---@param errors integer
---@param warnings integer
---@return "fine"|"caution"|"danger"
function M.condition(errors, warnings)
  if errors >= 3 then
    return "danger"
  end
  if errors > 0 or warnings >= 5 then
    return "caution"
  end
  return "fine"
end

return M
