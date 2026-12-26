-- One Claude per ticket, each in a tab of its own that takes the whole editor. Asking for a ticket
-- that already has one goes back to it, and a Claude that ends cleanly closes its tab and returns you
-- to where you were.
local M = {}

-- leaves Claude working and goes back, from terminal and normal mode alike
M.BACK = "<C-q>"
-- takes the step its tab proposes
M.NEXT = "<C-n>"

---@class ClaudeTab
---@field buf integer
---@field origin integer window it was opened from
---@field title string
---@field on_done? fun()
---@field trail? string where its ticket is, told beside the title
---@field hint? string the next step and the way back, told at the right end
---@field finished? boolean its work was done, so it was closed on purpose

---@type table<string, ClaudeTab>
local tabs = {}

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

local function notify(message)
  vim.notify(message, vim.log.levels.WARN, { title = "Claude" })
end

--- Whether a clean goodbye ended Claude: its own exit, or Ctrl-C.
---@param code integer
---@return boolean
function M.ended_well(code)
  return code == 0 or code == 130
end

--- Whether Claude is still at work on something.
---@param id string
---@return boolean
function M.alive(id)
  return tabs[id] ~= nil and vim.api.nvim_buf_is_valid(tabs[id].buf)
end

--- The terminal Claude works on something in.
---@param id string
---@return integer|nil
function M.buffer(id)
  return M.alive(id) and tabs[id].buf or nil
end

-- the window it was opened from, or the HUD when that one is gone
local function go_back(origin)
  vim.cmd.stopinsert()
  if vim.api.nvim_win_is_valid(origin) then
    return vim.api.nvim_set_current_win(origin)
  end
  require("yggdrasil.hud").open()
end

local function plain(text)
  return (text:gsub("%%", "%%%%"))
end

local function bar(tab)
  local title = plain(tab.title .. (tab.trail and "    " .. tab.trail or ""))
  return (" %s%%=%s "):format(title, plain(tab.hint or M.BACK .. " back, Claude keeps working"))
end

local function dress(win, tab)
  vim.wo[win][0].winbar = bar(tab)
  vim.wo[win][0].number = false
  vim.wo[win][0].relativenumber = false
  vim.wo[win][0].signcolumn = "no"
end

--- Whether you are looking at a Claude right now.
---@param id string
---@return boolean
function M.visible(id)
  return M.alive(id) and vim.api.nvim_get_current_buf() == tabs[id].buf
end

--- Goes to the Claude already working on something, bringing its tab back if it was closed.
---@param id string
---@return boolean found
function M.focus(id)
  if not M.alive(id) then
    return false
  end
  local tab = tabs[id]
  local win = vim.fn.win_findbuf(tab.buf)[1]
  if win then
    vim.api.nvim_set_current_win(win)
  else
    tab.origin = vim.api.nvim_get_current_win()
    vim.cmd("tab sbuffer " .. tab.buf)
    vim.t.name = tab.title
    dress(vim.api.nvim_get_current_win(), tab)
  end
  vim.cmd.startinsert()
  return true
end

--- The Claude on screen.
---@return string|nil id
function M.current()
  local buf = vim.api.nvim_get_current_buf()
  for id, tab in pairs(tabs) do
    if tab.buf == buf then
      return id
    end
  end
end

--- Says the next step over a Claude, beside its title.
---@param id string
---@param hint string
function M.tell(id, hint)
  local tab = tabs[id]
  if not tab then
    return
  end
  tab.hint = hint
  for _, win in ipairs(vim.fn.win_findbuf(tab.buf)) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      vim.wo[win][0].winbar = bar(tab)
    end
  end
end

--- The folder of the window you go back to from a Claude.
---@param id string
---@return string
function M.origin_dir(id)
  local tab = tabs[id]
  if M.visible(id) and tab.origin and vim.api.nvim_win_is_valid(tab.origin) then
    local place = vim.api.nvim_win_get_tabpage(tab.origin)
    return vim.fn.getcwd(vim.fn.win_id2win(tab.origin), vim.api.nvim_tabpage_get_number(place))
  end
  return vim.fn.getcwd()
end

--- Goes back to where a Claude was opened from and leaves it working.
---@param id string
function M.leave(id)
  if M.visible(id) then
    go_back(tabs[id].origin)
  end
end

-- puts a Claude nobody was looking at in a tab of its own, leaving you where you are
local function show_beside(tab)
  if #vim.fn.win_findbuf(tab.buf) > 0 then
    return
  end
  local here, typing = vim.api.nvim_get_current_win(), vim.api.nvim_get_mode().mode == "t"
  vim.cmd("tab sbuffer " .. tab.buf)
  vim.t.name = tab.title
  dress(vim.api.nvim_get_current_win(), tab)
  vim.api.nvim_set_current_win(here)
  if typing then
    vim.cmd.startinsert()
  end
end

-- closes what Claude left, moving the focus only when you were still looking at it
local function finish(id, code)
  local tab = tabs[id]
  tabs[id] = nil
  if not tab or vim.v.exiting ~= vim.NIL then
    return
  end
  if tab.on_done then
    tab.on_done()
  end
  changed()
  if not vim.api.nvim_buf_is_valid(tab.buf) then
    return
  end
  if not (tab.finished or M.ended_well(code)) then
    show_beside(tab)
    return notify(("%s ended with an error, its tab stays open"):format(tab.title))
  end
  local watching = vim.api.nvim_get_current_buf() == tab.buf
  if watching then
    go_back(tab.origin)
  end
  for _, win in ipairs(vim.fn.win_findbuf(tab.buf)) do
    pcall(vim.api.nvim_win_close, win, true)
  end
  pcall(vim.api.nvim_buf_delete, tab.buf, { force = true })
end

--- Ends a Claude whose work is done, which closes its tab like any clean goodbye.
---@param id string
function M.finish(id)
  if M.alive(id) then
    tabs[id].finished = true
    vim.fn.jobstop(vim.bo[tabs[id].buf].channel)
  end
end

local function command(opts)
  local argv = opts.launcher and vim.deepcopy(opts.launcher) or { "claude" }
  local settings = vim.fn.stdpath("config") .. "/claude-settings.json"
  if vim.fn.filereadable(settings) == 1 then
    vim.list_extend(argv, { "--settings", settings })
  end
  if opts.session then
    vim.list_extend(argv, { opts.resume and "--resume" or "--session-id", opts.session })
  end
  if opts.prompt then
    table.insert(argv, opts.prompt)
  end
  return argv
end

--- Whether a tab can open at all.
---@return boolean
function M.available()
  return vim.fn.executable("claude") == 1
end

-- its hooks tell the editor which tab they come from, see yggdrasil/summon
local function environment(id)
  return vim.tbl_extend("force", require("yggdrasil.editing").environment(), {
    YGGDRASIL_CLAUDE_PLACE = require("yggdrasil.summon.actions.sessions").tab_place(id),
  })
end

-- runs the job in a buffer that is already in the current window, which gives the terminal its size.
-- Only a job that started counts as a Claude at work
local function launch(opts, buf, origin)
  vim.bo[buf].buflisted = false
  local ok, job = pcall(vim.fn.jobstart, command(opts), {
    term = true,
    cwd = opts.dir,
    env = environment(opts.id),
    on_exit = vim.schedule_wrap(function(_, code)
      finish(opts.id, code)
    end),
  })
  if not ok or job <= 0 then
    return false
  end
  tabs[opts.id] =
    { buf = buf, origin = origin, title = opts.title, on_done = opts.on_done, trail = opts.trail }
  vim.bo[buf].bufhidden = "hide"
  vim.keymap.set({ "n", "t" }, M.BACK, function()
    local tab = tabs[opts.id]
    go_back(tab and tab.origin or origin)
  end, { buffer = buf, desc = "Back, Claude keeps working" })
  require("yggdrasil.links").attach(buf)
  return true
end

-- a hidden float as large as a tab stands in for the window, so Claude draws at its real size
local function launch_hidden(opts)
  local origin = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "hide"
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = vim.o.columns,
    height = math.max(10, vim.o.lines - 4),
    hide = true,
    noautocmd = true,
  })
  local started = vim.api.nvim_win_call(win, function()
    return launch(opts, buf, origin)
  end)
  vim.api.nvim_win_close(win, true)
  if not started then
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  return started
end

local function launch_tab(opts)
  local origin = vim.api.nvim_get_current_win()
  vim.cmd.tabnew()
  local buf = vim.api.nvim_get_current_buf()
  vim.cmd("silent tcd " .. vim.fn.fnameescape(opts.dir))
  vim.t.name = opts.title
  if not launch(opts, buf, origin) then
    vim.cmd("silent! tabclose!")
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
    if vim.api.nvim_win_is_valid(origin) then
      vim.api.nvim_set_current_win(origin)
    end
    return false
  end
  dress(vim.api.nvim_get_current_win(), tabs[opts.id])
  vim.cmd.startinsert()
  return true
end

--- Opens Claude on a prompt in its own tab, or goes to the one already working on the same thing.
--- A launcher starts Claude its own way and brings its own prompt. A quiet one works off the screen
--- until `focus` brings its tab. A session names Claude's conversation, picked up again with `resume`.
---@param opts { id: string, title: string, trail?: string, prompt?: string, launcher?: string[], session?: string, resume?: boolean, dir: string, quiet?: boolean, on_done?: fun() }
---@return boolean opened
function M.open(opts)
  if opts.quiet and M.alive(opts.id) or not opts.quiet and M.focus(opts.id) then
    return true
  end
  if not M.available() then
    notify("Claude's CLI is not installed")
    return false
  end
  if vim.fn.isdirectory(opts.dir) ~= 1 then
    notify(("%s cannot open, there is no folder %s"):format(opts.title, opts.dir))
    return false
  end
  local start = opts.quiet and launch_hidden or launch_tab
  if not start(opts) then
    notify(opts.title .. " could not start")
    return false
  end
  changed()
  return true
end

return M
