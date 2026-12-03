-- The HUD's pure logic: moving through a grid of slots, cycling tabs, scrolling, fitting text,
-- and composing rows of colored chunks into buffer lines with highlight marks.
local M = {}

M.MOVES = {
  h = { 0, -1 },
  l = { 0, 1 },
  k = { -1, 0 },
  j = { 1, 0 },
}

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

--- Returns how many slots fit in a width.
---@param width integer columns available
---@param slot_width integer one slot with its frame
---@return integer at least one
function M.columns_for(width, slot_width)
  return math.max(1, math.floor(width / slot_width))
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
---@return string[] lines, table[] marks as { row, start_byte, end_byte, hl, priority } with zero based rows, table<string, { row: integer, col: integer }> spots, zero based display cells
function M.compose(rows)
  local lines, marks, spots = {}, {}, {}
  for index, chunks in ipairs(rows) do
    local line, col = "", 0
    for _, chunk in ipairs(chunks) do
      if chunk.spot then
        spots[chunk.spot] = { row = index - 1, col = col }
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
  return lines, marks, spots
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

--- Picks the image a view draws for a region: its whole figure when the view shows one and the
--- region has it, its portrait otherwise.
---@param region { portrait?: string, figure?: string }
---@param shows_figures boolean
---@return string|nil file, boolean figure
function M.image_for(region, shows_figures)
  if shows_figures and region.figure then
    return region.figure, true
  end
  return region.portrait, false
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
---@param plans table[] each with an optional portrait { width, height }
---@return table|nil
function M.biggest_portrait(plans)
  local best, best_height = nil, -1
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
---@return integer|nil win, nil when no window shows it anymore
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
---@param hub_keys { key: string }[] the list from core.hud.keys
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

--- The HUD's highlight groups at rest, from the region's palette.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param plates boolean whether the tabs are plates (Resident Evil) or a rule (Elden Ring)
---@return table<string, table> groups for nvim_set_hl
function M.hud_groups(p, blend, plates)
  local surface = require("core.hud.actions.surface")
  local groups = {
    EldenHudTitle = { fg = p.yellow, bold = true },
    EldenHudTab = plates and { fg = p.subtext0, bg = surface.tones(p, blend).card }
      or { fg = p.overlay1 },
    EldenHudTabSel = plates and { fg = p.base, bg = p.yellow, bold = true }
      or { fg = p.yellow, bold = true },
    EldenHudRule = { fg = p.surface2 },
    EldenHudRuleSel = { fg = p.yellow },
    EldenHudSection = { fg = p.subtext0, italic = true },
    EldenHudName = { fg = p.text, bold = true },
    EldenHudDim = { fg = p.overlay0 },
    EldenHudFrame = { fg = p.overlay0 },
    EldenHudFrameSel = { fg = p.yellow, bold = true },
    EldenHudSlotSel = { bg = blend(p.yellow, p.base, 0.16) },
    EldenHudIcon = { fg = p.text },
    EldenHudKey = { fg = p.rosewater, bold = true },
    EldenHudCount = { fg = p.subtext1 },
    EldenHudDesc = { fg = p.subtext0 },
    EldenHudHint = { fg = p.overlay1 },
    EldenHudBanner = { fg = p.yellow, bold = true },
    -- the dressing room: hearts resting soft and dim, lit as the hub chases light around them,
    -- and the dressing table under the mirror
    EldenHudHeart = { fg = blend(p.pink, p.base, 0.45) },
    EldenHudHeartLit = { fg = blend(p.pink, "#FFFFFF", 0.75), bold = true },
    EldenHudDesk = { fg = p.surface1 },
    -- the dressing room's spotlight spills softly onto the pieces beside the selected one
    EldenHudSpotNear = { bg = blend(p.yellow, p.base, 0.06) },
    -- the Roundtable: the light that runs along the selected frame, the item's category and its lore
    EldenHudGlint = { fg = blend(p.yellow, "#FFFFFF", 0.55), bold = true },
    EldenHudCategory = { fg = p.peach, italic = true },
    EldenHudFlavor = { fg = p.overlay1, italic = true },
    -- the attaché case: its empty cells, the green ammo digits and the survivor's condition
    EldenHudCase = { fg = p.surface1 },
    EldenHudAmmo = { fg = p.green, bold = true },
    EldenHudFine = { fg = p.green, bold = true },
    EldenHudCaution = { fg = p.peach, bold = true },
    EldenHudDanger = { fg = p.red, bold = true },
  }
  local ambient = require("core.hud.actions.ambient")
  return vim.tbl_extend("force", groups, surface.groups(p, blend), ambient.groups(p, blend))
end

--- The selection lit up for the moment it lands: a stronger glow and a frame that turns to light,
--- faded back to rest right after so the eye follows the jump.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@return table<string, table>
function M.selection_flash(p, blend)
  local lit = blend(p.yellow, p.base, 0.38)
  return {
    EldenHudSlotSel = { bg = lit },
    EldenHudSlotEdge = { fg = lit },
    EldenHudFrameSel = { fg = blend(p.text, p.yellow, 0.6), bold = true },
  }
end

--- The groups sunk toward the background, where the HUD's entrance starts from.
---@param groups table<string, table>
---@param base string the background color
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param amount number how much of each color is left, 0 is the background itself
---@return table<string, table>
function M.sunk(groups, base, blend, amount)
  local out = {}
  for name, look in pairs(groups) do
    local copy = vim.deepcopy(look)
    for _, key in ipairs({ "fg", "bg" }) do
      if type(copy[key]) == "string" then
        copy[key] = blend(copy[key], base, amount)
      end
    end
    out[name] = copy
  end
  return out
end

-- how long the HUD takes to unveil itself from its first row to its last
M.CASCADE_MS = 420

--- The HUD halfway through its entrance: the rows above the front drawn, the ones under it still
--- blank, so the stage unveils itself from the top down.
---@param lines string[]
---@param marks table[] as compose returns them, zero based rows
---@param shown integer how many rows are drawn so far
---@return string[] lines, table[] marks
function M.cascade(lines, marks, shown)
  local out = {}
  for index, line in ipairs(lines) do
    out[index] = index <= shown and line or ""
  end
  local kept = vim.tbl_filter(function(mark)
    return mark[1] < shown
  end, marks)
  return out, kept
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
      { label, "EldenHudDim" },
      { (" "):rep(gap) },
      { value, "EldenHudName" },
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
---@return string[][] pages, at least one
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
  local step = M.MOVES[direction]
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

return M
