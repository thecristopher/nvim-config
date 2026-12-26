-- Claude and Codex share one fullscreen owner. Claude-specific callers keep window().
local actions = require("yggdrasil.claude_panel.actions")
local utils = require("yggdrasil.utils")

local M = {}

-- the window options fullscreen bends, to give back when it ends, nil while not fullscreen
local saved = nil
-- the panel that was fullscreen in a tab you left, so coming back finds it as it was
local away = nil

---The buffer claudecode runs Claude in, nil when it is not running.
---@return integer|nil
local function panel_buf()
  local ok, terminal = pcall(require, "claudecode.terminal")
  if not ok then
    return nil
  end
  local buf = terminal.get_active_terminal_bufnr()
  if buf and vim.api.nvim_buf_is_valid(buf) then
    return buf
  end
  return nil
end

M.buffer = panel_buf

--- The split showing the panel in this tab, nil when it is hidden.
---@return integer|nil
function M.window()
  local buf = panel_buf()
  if not buf then
    return nil
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_buf(win) == buf and vim.api.nvim_win_get_config(win).relative == "" then
      return win
    end
  end
  return nil
end

local function codex_window()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    local tool = vim.b[buf].sidekick_cli
    if
      tool
      and (tool.name == "codex" or tool.cmd and tool.cmd[1] == "codex")
      and vim.api.nvim_win_get_config(win).relative == ""
    then
      return win
    end
  end
end

M.codex_window = codex_window

--- Whether the panel has the whole editor right now.
---@return boolean
function M.is_fullscreen()
  return saved ~= nil
end

--- Columns the panel opens with in the editor as it is now.
---@return integer
function M.default_width()
  return actions.default_width(vim.o.columns)
end

local function enter_panel(win)
  vim.api.nvim_set_current_win(win)
  if vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "terminal" then
    vim.cmd.startinsert()
  end
end

local function fill(win)
  if vim.api.nvim_win_is_valid(win) then
    utils.set_width(win, vim.o.columns)
  end
end

local function end_fullscreen()
  if not saved then
    return
  end
  vim.o.winminwidth, vim.o.winwidth = saved.winminwidth, saved.winwidth
  local prior = saved
  saved = nil
  if
    prior.codex
    and vim.api.nvim_win_is_valid(prior.win)
    and vim.api.nvim_win_get_buf(prior.win) == prior.buf
  then
    utils.set_width(prior.win, prior.width)
  end
  require("yggdrasil.workbench.signals").transition(prior.codex)
  require("yggdrasil.hud").hide_portrait(false)
end

--- Releases the focus guard before deliberate navigation to an editor window.
function M.leave_fullscreen()
  away = nil
  if saved then
    end_fullscreen()
    require("yggdrasil.resize").reset()
  end
end

local function start_fullscreen(win)
  if saved then
    return
  end
  saved = {
    win = win,
    buf = vim.api.nvim_win_get_buf(win),
    codex = win == codex_window(),
    width = vim.api.nvim_win_get_width(win),
    winminwidth = vim.o.winminwidth,
    winwidth = vim.o.winwidth,
  }
  require("yggdrasil.hud").hide_portrait(true)
  enter_panel(win)
  -- the other windows fold down to their border instead of keeping a column each, and one that
  -- gets focus by accident grows a single column instead of twenty
  vim.o.winminwidth = 0
  vim.o.winwidth = 1
  fill(win)
  require("yggdrasil.workbench.signals").transition(saved.codex)
end

-- another tab gets its own window sizes back while the panel waits in this one
local function leave_tab()
  if not saved then
    return
  end
  local left = not saved.codex and { win = saved.win, buf = saved.buf } or nil
  end_fullscreen()
  away = left
end

local function shows(win, buf)
  return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf
end

-- back in the tab where the panel had the whole editor
local function return_to_tab()
  local left = away
  if not left or saved then
    return
  end
  if not shows(left.win, left.buf) then
    away = nil
    return
  end
  if vim.api.nvim_win_get_tabpage(left.win) == vim.api.nvim_get_current_tabpage() then
    away = nil
    start_fullscreen(left.win)
  end
end

local function focus_target(win, opened)
  if saved and win == saved.win then
    return "panel"
  end
  if vim.api.nvim_win_get_config(win).relative ~= "" then
    return "float"
  end
  return opened and "new" or "collapsed"
end

---Keeps fullscreen whole when focus lands elsewhere: anything that closes a float or looks for a
---main window can drop focus on a collapsed window, which would grow and squeeze Claude.
---@param win integer window that got focus
---@param opened boolean whether it was just created
local function guard(win, opened)
  local panel = saved and saved.win
  if not panel or not vim.api.nvim_win_is_valid(panel) or not vim.api.nvim_win_is_valid(win) then
    return
  end
  local action = actions.on_focus(focus_target(win, opened))
  if action == "release" then
    return M.leave_fullscreen()
  end
  if action == "back" then
    vim.api.nvim_set_current_win(panel)
  end
  fill(panel)
end

-- the panel takes the editor behind the franchise's way of travel (fog, door or portal), named
-- like the panel, unless the summoned panel is turned off
local function enter_arena(win)
  if vim.g.yggdrasil_summon == false then
    return start_fullscreen(win)
  end
  local buf = vim.api.nvim_win_get_buf(win)
  local title = win == codex_window() and "Codex"
    or require("yggdrasil.franchise").line("summon.menu")
  require("yggdrasil.fog").roll(title, {
    on_covered = function()
      if
        vim.api.nvim_win_is_valid(win)
        and vim.api.nvim_win_get_buf(win) == buf
        and vim.api.nvim_win_get_tabpage(win) == vim.api.nvim_get_current_tabpage()
      then
        start_fullscreen(win)
      end
    end,
  })
end

--- Lets the open panel take the whole editor, through the franchise's travel. Does nothing while it
--- is hidden or already fullscreen.
function M.fullscreen()
  local win = M.window()
  if win and not saved then
    enter_arena(win)
  end
end

--- Lets the panel take the whole editor, or puts every window back to its default size.
function M.toggle_fullscreen()
  if saved and saved.codex then
    end_fullscreen()
  end
  local win = M.window()
  if not win then
    -- not open yet, open it and go fullscreen once it is drawn
    vim.cmd("ClaudeCodeFocus")
    return vim.schedule(function()
      local opened = M.window()
      if opened then
        start_fullscreen(opened)
      end
    end)
  end
  if not saved then
    return enter_arena(win)
  end
  M.leave_fullscreen()
end

function M.toggle_codex()
  if saved then
    local was_codex = saved.codex
    end_fullscreen()
    if was_codex then
      return
    end
    require("yggdrasil.resize").reset()
  end
  local win = codex_window()
  if win then
    return enter_arena(win)
  end
  local tab = vim.api.nvim_get_current_tabpage()
  -- Use Sidekick's attach callback so cancelling the session picker leaves no pending toggle.
  require("sidekick.cli.state").with(function(state)
    local panel = state.terminal and state.terminal.win
    if
      not saved
      and panel
      and vim.api.nvim_get_current_tabpage() == tab
      and panel == codex_window()
    then
      enter_arena(panel)
    end
  end, { attach = true, show = true, focus = true, filter = { name = "codex" } })
end

local function keep_fullscreen()
  local owner = saved
  if owner then
    vim.schedule(function()
      if saved == owner then
        fill(owner.win)
      end
    end)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_claude_panel", { clear = true })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = keep_fullscreen })
  vim.api.nvim_create_autocmd({ "WinEnter", "WinNew" }, {
    group = group,
    callback = function(args)
      if not saved then
        return
      end
      local win = vim.api.nvim_get_current_win()
      local opened = args.event == "WinNew"
      -- floats get their config after WinNew, so look once the layout settles
      vim.schedule(function()
        guard(win, opened)
      end)
    end,
  })
  vim.api.nvim_create_autocmd("BufWinLeave", {
    group = group,
    callback = function(args)
      if away and args.buf == away.buf then
        away = nil
      end
      if saved and args.buf == saved.buf then
        end_fullscreen()
        -- the windows fullscreen folded to their border get their room back once the panel is gone
        vim.schedule(require("yggdrasil.resize").reset)
      end
    end,
  })
  vim.api.nvim_create_autocmd("TabLeave", {
    group = group,
    callback = leave_tab,
  })
  vim.api.nvim_create_autocmd("TabEnter", {
    group = group,
    -- whatever asked for this tab puts the focus where it wants first
    callback = vim.schedule_wrap(return_to_tab),
  })
  vim.api.nvim_create_user_command("CodexFullscreen", M.toggle_codex, {
    desc = "Toggle fullscreen for the Codex split",
  })
  vim.api.nvim_create_user_command("ClaudeFullscreen", M.toggle_fullscreen, {
    desc = "Let the Claude panel take the whole editor, or put the layout back",
  })
end

return M
