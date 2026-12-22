-- Remember geometry only. Never close an editor split to reconstruct a layout.
local M = {}
local api = vim.api
local modes = { "explore", "implement", "review", "restore" }
local function tree()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if
      vim.bo[api.nvim_win_get_buf(win)].filetype == "neo-tree"
      and api.nvim_win_get_config(win).relative == ""
    then
      return win
    end
  end
end
local function snapshot()
  local widths = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_get_config(win).relative == "" then
      table.insert(widths, { win, api.nvim_win_get_width(win) })
    end
  end
  local explorer = tree()
  local path, source
  if explorer then
    local state = require("neo-tree.sources.manager").get_state_for_window(explorer)
    path = state and state.path
    source = vim.b[api.nvim_win_get_buf(explorer)].neo_tree_source
  end
  return {
    widths = widths,
    focus = api.nvim_get_current_win(),
    tree = explorer,
    dir = path,
    source = source,
  }
end
local function focus(win)
  if win and vim.fn.win_id2win(win) > 0 then
    api.nvim_set_current_win(win)
  end
end
local function resize(win, width)
  if win and vim.fn.win_id2win(win) > 0 then
    pcall(require("yggdrasil.utils").set_width, win, width)
  end
end
function M.apply(mode)
  if not mode or mode == "" then
    return vim.ui.select(modes, { prompt = "Workspace layout" }, function(choice)
      if choice then
        M.apply(choice)
      end
    end)
  end
  if not vim.tbl_contains(modes, mode) then
    return vim.notify("Unknown layout", vim.log.levels.WARN, { title = "Layout" })
  end
  local panel = require("yggdrasil.claude_panel")
  if panel.is_fullscreen() then
    return vim.notify("Exit agent fullscreen first", vim.log.levels.INFO, { title = "Layout" })
  end
  if vim.t.ygg_review then
    if mode == "restore" then
      vim.cmd("DiffviewClose")
    else
      vim.notify("Restore before changing layout", vim.log.levels.INFO, { title = "Layout" })
    end
    return
  end
  if mode == "review" then
    local current = api.nvim_get_current_tabpage()
    vim.cmd("DiffviewOpen")
    if current ~= api.nvim_get_current_tabpage() then
      vim.t.ygg_review = true
    end
    return
  end
  local saved = vim.t.ygg_layout
  if not saved then
    if mode == "restore" then
      return
    end
    saved = snapshot()
    vim.t.ygg_layout = saved
  end
  local restore = mode == "restore"
  local show = mode == "explore" or (restore and saved.tree)
  local current = api.nvim_get_current_win()
  if show and not tree() then
    local dir = (restore and saved.dir) or require("yggdrasil.git").repo()
    require("neo-tree.command").execute({
      action = restore and saved.focus == saved.tree and "focus" or "show",
      source = (restore and saved.source) or "filesystem",
      dir = dir,
      position = "left",
    })
  elseif not show and tree() then
    vim.cmd("Neotree close")
  end
  if restore then
    for _, pair in ipairs(saved.widths) do
      resize(pair[1] == saved.tree and tree() or pair[1], pair[2])
    end
    focus(saved.focus == saved.tree and tree() or saved.focus)
    vim.t.ygg_layout = nil
  else
    local agent = panel.codex_window() or (package.loaded["claudecode.terminal"] and panel.window())
    resize(
      agent,
      math.min(panel.default_width(), math.floor(vim.o.columns * (show and 0.30 or 0.4)))
    )
    focus(current)
  end
end
function M.install()
  api.nvim_create_user_command("YggLayout", function(cmd)
    M.apply(cmd.args)
  end, {
    nargs = "?",
    complete = function()
      return modes
    end,
    desc = "Change workspace layout",
  })
end
return M
