-- Opens links. The terminal never sends Cmd to nvim, so Ctrl+click opens the url under the mouse
-- in any buffer, and <leader>to opens the last one printed in any terminal buffer. Every url on
-- screen wears YggLink (yggdrasil/links/decor.lua) and brightens on hover in terminals and
-- notifications. A file:line like the ones Claude Code prints opens in the editor at that line,
-- the way it does in a terminal outside nvim, only from terminals and notifications.
local actions = require("yggdrasil.links.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_links")

-- the link underlined right now: { buf, row, link }
local hovered

local function open(url)
  if not url then
    vim.notify("No link here", vim.log.levels.WARN, { title = "Links" })
    return
  end
  vim.ui.open(url)
end

-- the window the file opens in: the last one used outside a terminal, or a new split
local function editor_window()
  local previous = vim.fn.win_getid(vim.fn.winnr("#"))
  local candidates = vim.list_extend({ previous }, vim.api.nvim_tabpage_list_wins(0))
  for _, win in ipairs(candidates) do
    local buf = vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win)
    if buf and vim.bo[buf].buftype == "" and vim.api.nvim_win_get_config(win).relative == "" then
      return win
    end
  end
  vim.cmd("leftabove vsplit")
  return vim.api.nvim_get_current_win()
end

local function heading_row(anchor)
  for row, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    local title = line:match("^%s*#+%s+(.+)")
    if title then
      local slug = vim.fn.tolower(vim.trim(title)):gsub("[^%w_%-%s\128-\255]", ""):gsub("%s+", "-")
      if slug == anchor then
        return row
      end
    end
  end
end

local function open_file(link)
  vim.cmd.stopinsert()
  require("yggdrasil.claude_panel").leave_fullscreen()
  vim.api.nvim_set_current_win(editor_window())
  vim.cmd.edit(vim.fn.fnameescape(link.file))
  local row = link.row or (link.anchor and heading_row(link.anchor))
  if row then
    local last = vim.api.nvim_buf_line_count(0)
    pcall(vim.api.nvim_win_set_cursor, 0, { math.min(row, last), math.max((link.col or 1) - 1, 0) })
    vim.cmd("normal! zz")
  end
end

-- a file reference only counts when the file is there, so a word with a dot is not a link. A
-- terminal prints paths from its own folder, and nvim's may be another one by now
local function on_disk(link, buf)
  if link.url then
    return link
  end
  local folders = { vim.fn.getcwd() }
  local own = actions.terminal_folder(vim.api.nvim_buf_get_name(buf))
  if own then
    table.insert(folders, 1, own)
  end
  for _, folder in ipairs(folders) do
    local file = actions.resolve(link.path, folder)
    if vim.uv.fs_stat(file) then
      return vim.tbl_extend("force", link, { file = file })
    end
  end
  return nil
end

-- terminals print file references and notifications carry them, anywhere else a path is code
local function holds_files(buf)
  return vim.bo[buf].buftype == "terminal" or vim.bo[buf].filetype == "snacks_notif"
end

-- the link the mouse rests on: any url, and file references in terminals and notifications
local function link_under_mouse()
  local mouse = vim.fn.getmousepos()
  if mouse.winid == 0 or mouse.line == 0 then
    return nil
  end
  local buf = vim.api.nvim_win_get_buf(mouse.winid)
  local line = vim.api.nvim_buf_get_lines(buf, mouse.line - 1, mouse.line, false)[1]
  if not line then
    return nil
  end
  local link = holds_files(buf) and actions.link_at(line, mouse.column)
    or actions.url_link_at(line, mouse.column)
  if link and link.url then
    -- a long url the terminal wrapped opens whole, from whichever of its lines was clicked
    local first = math.max(0, mouse.line - 1 - 20)
    local lines = vim.api.nvim_buf_get_lines(buf, first, mouse.line + 20, false)
    local width = vim.api.nvim_win_get_width(mouse.winid)
    link.url = actions.url_across_lines(lines, mouse.line - first, mouse.column, width) or link.url
  end
  link = link and on_disk(link, buf)
  return link and { buf = buf, row = mouse.line - 1, link = link }
end

-- a notification whose link was opened has done its job
local function hide_notification(buf)
  local id = vim.b[buf].yggdrasil_notif_id
  if id then
    Snacks.notifier.hide(id)
  end
end

--- Opens the link under the mouse, and hides the notification it came from.
function M.open_under_mouse()
  local target = link_under_mouse()
  if target and target.link.file then
    open_file(target.link)
  else
    open(target and target.link.url)
  end
  if target then
    hide_notification(target.buf)
  end
end

--- Opens the link under the mouse when there is one, for a Ctrl+click that does something else
--- everywhere else, like going to a definition.
---@return boolean opened
function M.open_if_under_mouse()
  if not link_under_mouse() then
    return false
  end
  M.open_under_mouse()
  return true
end

local function same_link(a, b)
  return a and b and a.buf == b.buf and a.row == b.row and a.link.first == b.link.first
end

local function clear_hover()
  if hovered and vim.api.nvim_buf_is_valid(hovered.buf) then
    vim.api.nvim_buf_clear_namespace(hovered.buf, ns, 0, -1)
  end
  hovered = nil
end

local function show_hover()
  local target = link_under_mouse()
  if same_link(target, hovered) then
    return
  end
  clear_hover()
  if not target then
    return
  end
  pcall(vim.api.nvim_buf_set_extmark, target.buf, ns, target.row, target.link.first - 1, {
    end_col = target.link.last,
    hl_group = "YggLinkHover",
    priority = 200,
  })
  hovered = target
end

local function terminal_buffers()
  return vim.tbl_filter(function(buf)
    return vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "terminal"
  end, vim.api.nvim_list_bufs())
end

--- Opens the last link printed in a terminal, the current buffer first, then the newest terminal.
function M.open_last()
  local buffers = terminal_buffers()
  if vim.bo.buftype == "terminal" then
    table.insert(buffers, vim.api.nvim_get_current_buf())
  end
  -- newest buffers have the highest numbers, the current one went last on purpose
  for index = #buffers, 1, -1 do
    local buf = buffers[index]
    local win = vim.fn.bufwinid(buf)
    local width = win ~= -1 and vim.api.nvim_win_get_width(win) or nil
    local url = actions.last_url(vim.api.nvim_buf_get_lines(buf, 0, -1, false), width)
    if url then
      return open(url)
    end
  end
  open(nil)
end

--- Lets Ctrl+click open links inside a terminal buffer, and underlines them on hover.
---@param buf integer terminal buffer
function M.attach(buf)
  vim.keymap.set(
    { "n", "t" },
    "<C-LeftMouse>",
    M.open_under_mouse,
    { buffer = buf, desc = "Open link under the mouse" }
  )
  vim.keymap.set({ "n", "t" }, "<MouseMove>", function()
    -- extmarks cannot change while an expr mapping runs
    vim.schedule(show_hover)
    -- the move goes on to whoever else listens, like the program in the terminal
    return "<MouseMove>"
  end, { buffer = buf, expr = true, desc = "Underline the link under the mouse" })
end

-- a link reads as one at rest, in the theme's link color underlined in it, and brightens under
-- the mouse
local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  vim.api.nvim_set_hl(0, "YggLink", { fg = p.blue, sp = p.blue, underline = true })
  vim.api.nvim_set_hl(0, "YggLinkHover", { fg = p.sky, sp = p.sky, underline = true, bold = true })
end

function M.setup()
  define_highlights()
  require("yggdrasil.links.decor").setup()
  -- notifications never get focus first, so their links answer the editor's own Ctrl+click,
  -- which still jumps to the tag anywhere else
  vim.keymap.set("n", "<C-LeftMouse>", function()
    if not link_under_mouse() then
      return "<C-LeftMouse>"
    end
    -- nothing may open while an expr mapping runs
    vim.schedule(M.open_under_mouse)
    return ""
  end, { expr = true, desc = "Open the link under the mouse" })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("yggdrasil_links", { clear = true }),
    callback = define_highlights,
  })
end

return M
