-- Pure pieces of the editor's chrome: mode names, notification titles, the gutter's fading
-- numbers, the picker frames and the command line titles. Nothing here touches the UI.
local level_icon = require("yggdrasil.skin.actions").level_icon

local M = {}

local MODES = {
  i = "insert",
  v = "visual",
  V = "visual",
  ["\22"] = "visual",
  s = "visual",
  S = "visual",
  ["\19"] = "visual",
  R = "replace",
  c = "command",
  r = "command",
  ["!"] = "terminal",
  t = "terminal",
}

---The lualine mode an nvim mode belongs to.
---@param mode string|nil as nvim_get_mode or ModeChanged reports it
---@return "normal"|"insert"|"visual"|"replace"|"command"|"terminal"
function M.mode_name(mode)
  return MODES[(mode or "n"):sub(1, 1)] or "normal"
end

---What the statusline calls a mode in the franchise in use.
---@param mode string|nil
---@param chrome table lore.chrome
---@return string
function M.mode_label(mode, chrome)
  local name = M.mode_name(mode)
  return (chrome.modes or {})[name] or name:upper()
end

--- The mode's name as it turns over on the badge: the letters show from the left, the rest of its
--- width kept blank so the statusline never jumps.
---@param label string
---@param t number 0 to 1
---@return string
function M.reveal(label, t)
  local chars = vim.fn.strchars(label)
  local shown = math.ceil(chars * math.max(0, math.min(1, t)))
  local text = vim.fn.strcharpart(label, 0, shown)
  return text .. (" "):rep(vim.api.nvim_strwidth(label) - vim.api.nvim_strwidth(text))
end

local LEVELS = { [0] = "trace", "debug", "info", "warn", "error" }

---The title a notification wears: its own when it has one, the franchise's word for its level otherwise.
---@param title string|nil
---@param level string|integer|nil "info" or vim.log.levels.INFO
---@param chrome table lore.chrome
---@return string
function M.notify_title(title, level, chrome)
  if title and vim.trim(title) ~= "" then
    return title
  end
  local name = M.level_name(level)
  return (chrome.notify or {})[name] or name
end

--- Returns a notification level's name, whether it came as a number or a name.
---@param level integer|string|nil
---@return string
function M.level_name(level)
  if type(level) == "number" then
    return LEVELS[level] or "info"
  end
  if type(level) == "string" then
    return level
  end
  return "info"
end
local level_name = M.level_name

---The notification history as buffer lines and highlight marks: the hour, the icon, the title in the
---color of its level and how many times it came, then the message, its later lines indented.
---@param notifs table[] snacks notifications, newest first
---@param chrome table lore.chrome
---@param icons table<string, string>|nil skin.icons, for notifications that brought no glyph
---@return string[] lines, { row: integer, first: integer, last: integer, group: string }[] marks zero based rows, byte columns
function M.history_lines(notifs, chrome, icons)
  local lines, marks = {}, {}
  for _, notif in ipairs(notifs) do
    local name = level_name(notif.level)
    local level_group = "SnacksNotifierTitle" .. name:sub(1, 1):upper() .. name:sub(2)
    local parts = {
      { os.date("%H:%M", notif.added), "SnacksNotifierHistoryDateTime" },
      {
        level_icon(icons, name, notif.icon),
        "SnacksNotifierIcon" .. name:sub(1, 1):upper() .. name:sub(2),
      },
      { M.notify_title(notif.title, name, chrome), level_group },
      { (notif.times or 1) > 1 and "×" .. notif.times or "", "SnacksNotifierHistoryTitle" },
    }
    local prefix, row = "", #lines
    for _, part in ipairs(parts) do
      if part[1] ~= "" then
        table.insert(
          marks,
          { row = row, first = #prefix, last = #prefix + #part[1], group = part[2] }
        )
        prefix = prefix .. part[1] .. " "
      end
    end
    local message = vim.split(notif.msg or "", "\n", { plain = true })
    table.insert(lines, prefix .. message[1])
    local indent = (" "):rep(vim.fn.strdisplaywidth(prefix))
    for index = 2, #message do
      table.insert(lines, indent .. message[index])
    end
  end
  return lines, marks
end

-- how bright each line number stays as it moves away from the cursor, nearest first
M.GUTTER_STEPS = { 0.85, 0.68, 0.55, 0.44, 0.34 }
-- the faintest a number may get and still be read for a relative jump
M.GUTTER_FLOOR = 3.0

---The color of a line number at one step of the fade, never fainter than GUTTER_FLOOR.
---@param p table region palette
---@param index integer step in GUTTER_STEPS, 1 is the nearest to the cursor
---@return string "#RRGGBB"
function M.number_color(p, index)
  local themes = require("yggdrasil.themes.actions")
  local fg = themes.blend(p.subtext1, p.base, M.GUTTER_STEPS[index])
  if themes.contrast(fg, p.base) < M.GUTTER_FLOOR then
    fg = themes.tint_to_contrast(p.subtext1, p.base, M.GUTTER_FLOOR)
  end
  if index == 1 then
    fg = themes.blend(p.yellow, fg, 0.35)
  end
  return fg
end

---The highlight group of a relative line number, nil on the cursor line of the window in focus.
---Every number of a window out of focus takes the faintest step, so the eye finds the active one.
---@param relnum integer
---@param focused? boolean false for a window out of focus, defaults to true
---@return string|nil
function M.number_group(relnum, focused)
  if focused == false then
    return "YggNr" .. #M.GUTTER_STEPS
  end
  if relnum <= 0 then
    return nil
  end
  return "YggNr" .. math.min(relnum, #M.GUTTER_STEPS)
end

---Paints the number of a statuscolumn with the group of its distance to the cursor.
---@param column string the statuscolumn string snacks built, its number as "%=<n> "
---@param relnum integer
---@param focused? boolean false for a window out of focus
---@return string
function M.paint_number(column, relnum, focused)
  local group = M.number_group(relnum, focused)
  if not group then
    return column
  end
  return (column:gsub("%%=(%d+) ", "%%=%%#" .. group .. "#%1 %%*", 1))
end

local function walk(box, fn)
  fn(box)
  for _, child in ipairs(box) do
    if type(child) == "table" then
      walk(child, fn)
    end
  end
end

---Frames a picker layout in the franchise: the title between its ornaments, the preview named
---the franchise's way, every title centered.
---@param layout table snacks picker layout config
---@param ornament string[] like { "▐ ", " ▌" }
---@param examine string what the preview is called while nothing is selected
---@return table
function M.frame_layout(layout, ornament, examine)
  local framed = vim.deepcopy(layout)
  walk(framed.layout or {}, function(box)
    if type(box.title) ~= "string" then
      return
    end
    if box.title:find("{title}", 1, true) then
      -- live and flags stay outside, empty they would leave a gap inside the ornaments
      box.title = box.title:gsub("{title}", ornament[1] .. "{title}" .. ornament[2], 1)
    elseif box.title:find("{preview", 1, true) then
      box.title = ornament[1] .. "{preview:" .. examine .. "}" .. ornament[2]
    end
    box.title_pos = "center"
  end)
  return framed
end

---The command line formats noice shows, titled and marked the franchise's way.
---@param chrome table lore.chrome
---@param glyphs { icon: string, search: string } skin.cmdline
---@param ornament string[] like { "▐ ", " ▌" }
---@return table<string, table> noice cmdline.format entries
function M.cmdline_formats(chrome, glyphs, ornament)
  local function titled(text)
    return " " .. ornament[1] .. text .. ornament[2] .. " "
  end
  return {
    cmdline = { pattern = "^:", icon = glyphs.icon, lang = "vim", title = titled(chrome.cmdline) },
    search_down = {
      kind = "search",
      pattern = "^/",
      icon = glyphs.search .. " ",
      lang = "regex",
      title = titled(chrome.search),
    },
    search_up = {
      kind = "search",
      pattern = "^%?",
      icon = glyphs.search .. " ",
      lang = "regex",
      title = titled(chrome.search),
    },
  }
end

-- the column code should stay within when the buffer sets no textwidth
M.RULER_DEFAULT = 100

---The last column code should reach: the buffer's textwidth, or the default when it has none.
---@param textwidth integer
---@return integer
function M.ruler_limit(textwidth)
  return textwidth > 0 and textwidth or M.RULER_DEFAULT
end

---Whether a buffer has a column worth keeping: code without wrap, or any buffer with a textwidth
---of its own (a commit message keeps its 72). Wrapped prose has no column to stay within.
---@param textwidth integer
---@param wrap boolean
---@return boolean
function M.ruler_applies(textwidth, wrap)
  return textwidth > 0 or not wrap
end

---The match pattern for the part of every line that runs past the limit.
---@param limit integer
---@return string
function M.overflow_pattern(limit)
  return ("\\%%>%dv.\\+"):format(limit)
end

---A terminal buffer's name the way a person says it: the shell and its toggleterm number.
---@param bufname string like "term://~/repo//4242:/bin/zsh;#toggleterm#1"
---@return string like "zsh #1", or "terminal" when the name says nothing usable
function M.terminal_title(bufname)
  local command = bufname:match("^term://.-//%d+:([^;]+)") or ""
  local shell = vim.fs.basename(vim.trim(command):match("^(%S+)") or "")
  local number = bufname:match("#toggleterm#(%d+)")
  local title = shell ~= "" and shell or "terminal"
  return number and (title .. " #" .. number) or title
end

-- what git says about a file, the same glyphs in the statusline and the explorer. A change is a
-- delta, the pencil already means a hint
M.GIT = {
  added = "󰐕",
  modified = "󰇂",
  removed = "󰍴",
  renamed = "󰁕",
  untracked = "󰎔",
  staged = "󰄬",
  unmerged = "󰘬",
  ignored = "󰈉",
  conflict = "󰀦",
}

-- the gutter tells the git state by shape as well as by color: a solid bar was added, a broken one
-- changed, a dotted one git does not know, and the same marks in double lines are already staged
M.GIT_SIGNS = {
  unstaged = {
    add = "▎",
    change = "┇",
    delete = "▁",
    topdelete = "▔",
    changedelete = "┻",
    untracked = "┊",
  },
  staged = { add = "║", change = "╫", delete = "╩", topdelete = "╦", changedelete = "╬" },
}

--- The gutter's git marks as gitsigns takes them.
---@param marks table<string, string> one side of GIT_SIGNS
---@return table<string, { text: string }>
function M.git_signs(marks)
  local signs = {}
  for state, text in pairs(marks) do
    signs[state] = { text = text }
  end
  return signs
end

local PANELS = { lazy = "Lazy", trouble = "Trouble" }

---What the statusline calls a side panel, so the bar keeps its pieces while one has the focus.
---@param filetype string
---@param chrome table lore.chrome
---@return string|nil nil when the buffer is no panel
function M.panel_name(filetype, chrome)
  if filetype == "neo-tree" then
    return chrome.tree
  end
  return PANELS[filetype]
end

---The cursor's position behind its pin. The blanks that keep its width steady go before the pin,
---never between the two.
---@param position string lualine's location, like " 13:5 "
---@return string
function M.position(position)
  local blanks, rest = position:match("^(%s*)(.*)$")
  return blanks .. "󰍎 " .. rest
end

-- the narrowest editor each statusline piece still shows in. Mode, path, diagnostics, alerts and
-- position always do, the rest leave in this order instead of lualine cutting the bar with "<"
M.STATUSLINE_MIN = {
  threads = 110,
  reviews = 110,
  ci = 100,
  branch = 80,
  approval = 90,
  music = 60,
}

-- the columns the other pieces take in each tier, so the path gets what is left. A wider tier shows
-- more pieces, so its path never gets less than the tier under it had at its widest
local PATH_RESERVE = {
  { min = 110, reserve = 86 },
  { min = 80, reserve = 60 },
  { min = 0, reserve = 30 },
}
M.PATH_MIN = 16
M.BRANCH_MAX = 24

--- How many columns the file's path may take in a statusline this wide.
---@param columns integer
---@return integer
function M.path_budget(columns)
  for index, tier in ipairs(PATH_RESERVE) do
    if columns >= tier.min then
      local below = PATH_RESERVE[index + 1]
      local floor = below and (tier.min - 1 - below.reserve) or M.PATH_MIN
      return math.max(M.PATH_MIN, floor, columns - tier.reserve)
    end
  end
  return M.PATH_MIN
end

-- what a branch takes besides its name, the least of it worth showing, and the same for the path
local BRANCH_FRAME, BRANCH_MIN, PATH_FRAME = 5, 10, 3

--- The cells a list of statusline pieces takes, each with its padding and its separator.
---@param texts string[] as the pieces give them, highlight codes included, empty ones take nothing
---@return integer
function M.bar_width(texts)
  local width = 0
  for _, text in ipairs(texts) do
    local plain = text:gsub("%%#.-#", ""):gsub("%%%*", ""):gsub("%%%%", "%%")
    if plain ~= "" then
      width = width + vim.fn.strdisplaywidth(plain) + 3
    end
  end
  return width
end

--- What the diagnostics of a buffer take in the statusline, one mark and its count per level.
---@param counts table<integer, integer> from vim.diagnostic.count
---@return string
function M.diagnostics_text(counts)
  local levels = {}
  for _, count in pairs(counts) do
    if count > 0 then
      table.insert(levels, "x " .. count)
    end
  end
  return table.concat(levels, " ")
end

--- Shares what the other pieces leave between the branch and the path: the path keeps its minimum,
--- the branch gives its cells up first, and neither grows past what it had.
---@param columns integer
---@param taken integer cells of every other piece
---@param branch integer cells of the branch's name, 0 when it does not show
---@return { branch: integer, path: integer }
function M.bar_room(columns, taken, branch)
  local free = columns - taken - PATH_FRAME
  local most = math.min(M.path_budget(columns), math.floor(columns * 0.32))
  if branch == 0 then
    return { branch = 0, path = math.max(1, math.min(most, free)) }
  end
  local wanted = math.min(branch, M.BRANCH_MAX)
  local short = math.min(wanted, BRANCH_MIN)
  local given = math.max(short, math.min(wanted, free - BRANCH_FRAME - M.PATH_MIN))
  return { branch = given, path = math.max(1, math.min(most, free - BRANCH_FRAME - given)) }
end

--- Which match of the search the cursor is on, for the statusline.
---@param count table from vim.fn.searchcount
---@return string like "󰍉 3/12", "󰍉 3/999+" when there are more than it counts, empty with no match
function M.search_label(count)
  if (count.total or 0) == 0 then
    return ""
  end
  if count.incomplete == 0 then
    return ("󰍉 %d/%d"):format(count.current, count.total)
  end
  local top = count.maxcount or count.total
  local current = count.current > top and top .. "+" or tostring(count.current)
  return ("󰍉 %s/%s+"):format(current, math.min(count.total, top))
end

local function cut_end(text, max)
  return require("yggdrasil.ui.text").fit(text, max)
end

--- Fits a path in a width, dropping folders from the front first so the file's name always shows.
---@param path string
---@param max integer columns
---@return string
function M.fit_path(path, max)
  if vim.fn.strdisplaywidth(path) <= max then
    return path
  end
  local parts = vim.split(path, "/", { plain = true })
  local kept = parts[#parts]
  if vim.fn.strdisplaywidth(kept) + 2 > max then
    return cut_end(kept, max)
  end
  for index = #parts - 1, 1, -1 do
    local longer = parts[index] .. "/" .. kept
    if vim.fn.strdisplaywidth(longer) + 2 > max then
      break
    end
    kept = longer
  end
  return "…/" .. kept
end

--- Shortens a long branch name, so it never pushes the path off the bar.
---@param branch string
---@param max? integer characters, M.BRANCH_MAX by default
---@return string
function M.short_branch(branch, max)
  return cut_end(branch, max or M.BRANCH_MAX)
end

-- Let the file breathe while typing and keep Git information prominent in a draft.
function M.in_context(piece, kind, ft, mode)
  -- the HUD already shows the branch, the song and the reviews in its own sheet
  if ft == "yggdrasil_hud" then
    return false
  end
  if piece == "music" or piece == "approval" then
    return true
  end
  if kind == "acwrite" or ft == "diff" then
    return piece == "branch" or piece == "threads" or piece == "ci"
  end
  if kind == "terminal" then
    return piece == "branch" or piece == "ci"
  end
  if mode:sub(1, 1) == "i" then
    return piece == "branch"
  end
  return true
end

---Whether a statusline piece fits an editor this wide.
---@param piece string a key of STATUSLINE_MIN, anything else always shows
---@param columns integer
---@return boolean
function M.shows(piece, columns)
  return columns >= (M.STATUSLINE_MIN[piece] or 0)
end

---Whether a buffer holds something with a name worth saying in the statusline:
---files and help pages do, the HUD, pickers, prompts and lists do not.
---@param buftype string
---@return boolean
function M.names_itself(buftype)
  return buftype == "" or buftype == "help"
end

---The completion menu's columns: in code the label and its kind, in the command line only the
---label, since blink calls every command and path there a Property, which tells nothing.
---@param mode string blink's context mode, "default" or "cmdline"
---@return table[] blink draw columns
function M.completion_columns(mode)
  if mode == "cmdline" then
    return { { "label", "label_description", gap = 1 } }
  end
  return {
    { "label", "label_description", gap = 1 },
    { "kind_icon", "kind", gap = 1 },
  }
end

---Where the urls sit in a notification's lines, so each can be underlined and opened.
---@param lines string[]
---@return { row: integer, first: integer, last: integer, url: string }[] zero based rows, zero based byte columns with last exclusive
function M.url_marks(lines)
  local marks = {}
  for row, line in ipairs(lines) do
    for _, link in ipairs(require("yggdrasil.links.actions").links_in(line)) do
      if link.url then
        table.insert(
          marks,
          { row = row - 1, first = link.first - 1, last = link.last, url = link.url }
        )
      end
    end
  end
  return marks
end

return M
