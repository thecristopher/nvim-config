-- Resting at a Site of Grace: after a long idle in Ghostty the world dims, embers rise, and any key
-- wakes you.
local banner = require("yggdrasil.banner.actions")
local ease = require("yggdrasil.motion.actions")
local keys = require("yggdrasil.motion.actions.keys")

local M = {}

M.DEFAULT_AFTER_MS = 5 * 60 * 1000
M.FADE_MS = 1600
-- fully dark, the editor behind it only distracts from where you rest
M.DEEPEST_ALPHA = 1

-- only drift off from normal mode, nobody wants to be ambushed mid sentence
function M.should_rest(opts)
  if opts.resting or not opts.enabled then
    return false
  end
  if opts.mode ~= "n" then
    return false
  end
  return opts.idle >= (opts.after or M.DEFAULT_AFTER_MS)
end

M.GHOSTTY_BUNDLE = "com.mitchellh.ghostty"

--- Reads the probe's output: the app in front and the seconds since the last key pressed
--- anywhere, so moving or clicking the mouse never counts as being there.
---@param output string "<bundle id> <seconds>"
---@return { front: boolean, key_idle: integer }|nil probe nil when either piece is missing
function M.parse_probe(output)
  local bundle, seconds = output:match("^(%S+) ([%d%.]+)")
  if not bundle then
    return nil
  end
  return { front = bundle == M.GHOSTTY_BUNDLE, key_idle = math.floor(tonumber(seconds) * 1000) }
end

--- Tells whether a key wakes the rest: only one typed on the keyboard, never the mouse moving,
--- clicking or scrolling, nor a key a plugin fed.
---@param typed string the key as typed, through keytrans, empty when nothing was typed
---@return boolean
function M.wakes(typed)
  return keys.kind(typed) == "key"
end

-- how much before the threshold the probe starts asking, a few watch ticks since it answers late
local NEAR_MS = 15000

--- Tells whether it is time to ask how long Ghostty has been idle: only once this nvim's own idle
--- and what the last answer said could both reach the threshold soon, since each question starts a
--- process.
---@param own integer milliseconds since this nvim last saw a key or woke
---@param known integer|nil milliseconds since Ghostty last saw a key, by the last answer
---@param after integer|nil the threshold, nil for the default one
---@return boolean
function M.asks(own, known, after)
  return math.min(own, known or math.huge) >= (after or M.DEFAULT_AFTER_MS) - NEAR_MS
end

--- Returns when Ghostty last saw a key. While it is in front that is the last key anywhere, once
--- another app takes the front, keys there no longer count and the moment stays put.
---@param probe { front: boolean, key_idle: integer }
---@param previous integer|nil the moment the last probe returned, nil before the first one
---@param now integer milliseconds on the same clock as previous
---@param unseen integer|nil milliseconds since a probe last saw Ghostty in front, nil once one saw it
---behind. After a long one nobody knows when the last key was, so it counts from now
---@return integer
function M.ghostty_active_at(probe, previous, now, unseen)
  if probe.front then
    return now - probe.key_idle
  end
  if unseen and unseen > NEAR_MS then
    return now
  end
  return previous or now
end

--- Returns how long nobody has been here: Ghostty's idle, cut short by this nvim's own last wake.
--- The probe answers a tick late, so right after a wake it can still report the idle from before.
---@param own integer milliseconds since this nvim last saw a key or woke
---@param ghostty integer|nil milliseconds since Ghostty last saw a key, nil until the probe answers
---@return integer
function M.idle(own, ghostty)
  return math.min(own, ghostty or 0)
end

--- Reads the rest every nvim in Ghostty shares: "rest" or "awake" and when it changed.
---@param line string|nil the shared file's first line
---@return { resting: boolean, at: integer }|nil shared nil when the line is missing or broken
function M.parse_shared(line)
  local state, at = (line or ""):match("^(%a+) (%d+)$")
  if state ~= "rest" and state ~= "awake" then
    return nil
  end
  return { resting = state == "rest", at = tonumber(at) }
end

--- Writes the shared rest as its file's line.
---@param resting boolean
---@param at integer epoch milliseconds
---@return string
function M.format_shared(resting, at)
  return ("%s %d"):format(resting and "rest" or "awake", at)
end

--- Decides what this nvim does about the shared rest: follow another tab into it, wake with it,
--- or nothing. Only changes newer than the last one seen count, so a rest left from before this
--- nvim started never pulls it in.
---@param shared { resting: boolean, at: integer }|nil
---@param seen integer epoch milliseconds of the last change this nvim followed or made
---@param resting boolean whether this nvim rests right now
---@return "rest"|"wake"|nil
function M.follow(shared, seen, resting)
  if not shared or shared.at <= seen or shared.resting == resting then
    return nil
  end
  return shared.resting and "rest" or "wake"
end

-- hands off the keyboard for this long are not in the middle of anything
local CALM_MS = 30000

--- Tells whether this nvim can follow another tab into the rest now, or keeps it for later: never out
--- of insert, a terminal or any other mode that is not normal, nor right after keys typed here since.
---@param here { mode: string, own: integer, since: integer } own is this nvim's idle and since how
---long ago the other tab rested, both in milliseconds
---@return boolean
function M.may_follow(here)
  if here.mode ~= "n" then
    return false
  end
  return here.own >= here.since or here.own >= CALM_MS
end

-- how dark the veil is, sinking in slowly so it feels like dusk and not a power cut
function M.veil_alpha(elapsed)
  return M.DEEPEST_ALPHA * ease.ease("in_out_sine", ease.progress(elapsed, M.FADE_MS))
end

-- the words come in after the dark has mostly settled
function M.text_alpha(elapsed)
  return ease.ease("out_cubic", ease.progress(elapsed - M.FADE_MS * 0.5, M.FADE_MS))
end

M.TYPE_MS = 85

--- Returns how much of a line the typewriter has written so far, and whether it is done.
---@param text string
---@param elapsed number milliseconds since the rest began
---@return string written, boolean done
function M.typed(text, elapsed)
  local length = vim.fn.strchars(text)
  local chars = math.max(0, math.min(length, math.floor((elapsed - M.FADE_MS * 0.5) / M.TYPE_MS)))
  return vim.fn.strcharpart(text, 0, chars), chars >= length
end

-- the grace's menu, the first entry lit like the game's cursor and the rest waiting under it
local function grace_menu(words, mark)
  local lines = {}
  for index, entry in ipairs(words.grace_menu or {}) do
    local first = index == 1
    table.insert(lines, {
      text = (first and mark or (" "):rep(vim.fn.strdisplaywidth(mark))) .. entry,
      group = first and "YggRestTitle" or "YggRestSub",
      gap = first and 2 or 0,
      menu = true,
    })
  end
  return lines
end

local function grace_lines(words, region_title)
  local mark = ((require("yggdrasil.franchise").current().skin or {}).ornament or { "◈ " })[1]
  local lines = {
    { text = "󰫢", group = "YggRestTitle", gap = 0 },
    { text = banner.spaced(words.site), group = "YggRestTitle", gap = 1 },
    { text = region_title, group = "YggRestSub", gap = 1 },
  }
  vim.list_extend(lines, grace_menu(words, mark))
  table.insert(lines, { text = words.rise, group = "YggRestHint", gap = 3 })
  return lines
end

-- the safe room asks before it saves, and counts the ribbons you have used this run
local function typewriter_lines(words, region_title, ribbons)
  return {
    { text = "󰼭", group = "YggRestTitle", gap = 0 },
    { text = banner.spaced(words.site), group = "YggRestTitle", gap = 1 },
    { text = region_title, group = "YggRestSub", gap = 1 },
    { text = words.typewriter, group = "YggRestTitle", gap = 2, typed = true },
    { text = ("%s ×%d"):format(words.ink_ribbons, ribbons or 0), group = "YggRestSub", gap = 1 },
    { text = words.rise, group = "YggRestHint", gap = 3 },
  }
end

--- What the rest says under the repo's tree: where you are, and how to come back.
---@param words table the lore's words
---@param region_title string
---@param screen { words_row: integer, lines: integer }
---@return { text: string, row: integer, tone: string, fg?: string, alpha?: number }[] tone is a palette slot
function M.tree_words(words, region_title, screen)
  local under = table.concat({ region_title, words.back_soon or "" }, "   ·   ")
  return {
    { text = under, tone = "text", row = screen.words_row },
    { text = words.rise, tone = "subtext0", row = screen.lines - 1 },
  }
end

--- The word carved on the water while you rest, the plain one when the world's cannot be carved.
---@param words table the lore's words
---@return string
function M.carved_word(words)
  local word = (words.resting or ""):upper()
  return require("yggdrasil.opening.actions").carvable(word) and word or "REST"
end

--- Which rest fits here: the tree needs room for its crown and its word, a small screen rests by
--- the fire instead.
---@param style string
---@param columns integer
---@param lines integer
---@return string
function M.style_for(style, columns, lines)
  local opening = require("yggdrasil.opening.actions")
  local cramped = columns < opening.MIN_COLUMNS or lines < opening.MIN_LINES
  return style == "world_tree" and cramped and "embers" or style
end

--- Whether the tree needs another frame: out of focus it stops once the night has settled, so the
--- tabs nobody looks at cost nothing.
---@param elapsed number
---@param focused boolean
---@return boolean
function M.sways(elapsed, focused)
  return focused or elapsed < M.FADE_MS * 2
end

-- what a window too short for the whole scene keeps: the mark, the place and the way back
local function compact(lines, height)
  local mark, place, hint = lines[1], lines[3], lines[#lines]
  local kept = height >= 3 and { mark, place, hint } or { place, hint }
  kept = vim.list_slice(kept, 1, height)
  local room = height >= #kept + 2 and 1 or 0
  return vim.tbl_map(function(line)
    local gap = line == hint and room or 0
    return vim.tbl_extend("force", line, { gap = gap })
  end, kept)
end

local function rows_of(lines)
  local rows = 0
  for _, line in ipairs(lines) do
    rows = rows + line.gap + 1
  end
  return rows
end

local function lines_for(style, words, region_title, ribbons)
  if style == "typewriter" then
    return typewriter_lines(words, region_title, ribbons)
  end
  return grace_lines(words, region_title)
end

--- Where each line of text goes, centered as a block a little above the middle. A window too short for
--- all of it keeps the mark, the place and how to wake.
---@param width integer
---@param height integer
---@param region_title string
---@param opts { style: string|nil, ribbons: integer|nil }|nil style "typewriter" writes the save prompt
---@return { text: string, row: integer, col: integer }[]
function M.layout(width, height, region_title, opts)
  opts = opts or {}
  local words = require("yggdrasil.franchise").current().words
  local lines = lines_for(opts.style, words, region_title, opts.ribbons)
  local row = math.max(0, math.floor(height * 0.4) - math.floor(#lines / 3))
  if row + rows_of(lines) > height then
    lines = compact(lines, height)
    row = math.floor((height - rows_of(lines)) / 2)
  end
  -- a menu is one block: centered as a whole, its entries lined up on the left
  local menu_width = 0
  for _, line in ipairs(lines) do
    if line.menu then
      menu_width = math.max(menu_width, vim.fn.strdisplaywidth(line.text))
    end
  end
  local placed = {}
  for _, line in ipairs(lines) do
    row = row + line.gap
    local width_of = line.menu and menu_width or vim.fn.strdisplaywidth(line.text)
    table.insert(placed, {
      row = row,
      col = banner.center_col(width, width_of),
      text = line.text,
      group = line.group,
      typed = line.typed,
    })
    row = row + 1
  end
  return placed
end

return M
