-- Brings a saved session back behind a travel without uncovering the page: the script `:mksession`
-- writes starts with `:only`, which closes every float, the travel's own with them.
local actions = require("yggdrasil.repos.actions")

local M = {}

local function floating(win)
  return vim.api.nvim_win_get_config(win).relative ~= ""
end

--- Leaves one window in the tab and every float where it is, `:only` for a covered screen.
function M.close_splits()
  local splits = vim.tbl_filter(function(win)
    return not floating(win)
  end, vim.api.nvim_tabpage_list_wins(0))
  if floating(0) then
    vim.api.nvim_set_current_win(splits[1])
  end
  local kept = vim.api.nvim_get_current_win()
  for _, win in ipairs(splits) do
    if win ~= kept then
      pcall(vim.api.nvim_win_close, win, false)
    end
  end
end

-- the session of the branch checked out, or the repo's own when the branch has none
local function current_file()
  local persistence = require("persistence")
  for _, file in ipairs({ persistence.current(), persistence.current({ branch = false }) }) do
    if vim.fn.filereadable(file) == 1 then
      return file
    end
  end
  return nil
end

local function is_file(buf)
  return vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= ""
end

-- the project's files the session brought back as buffers, without the ones that are gone
local function files_under(root)
  local files = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if
      vim.bo[buf].buflisted
      and is_file(buf)
      and actions.is_inside(name, root)
      and vim.fn.filereadable(name) == 1
    then
      table.insert(files, name)
    end
  end
  return files
end

-- a session saved from the HUD or Claude's panel has no window on a file, so it lands on one
local function land()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if not floating(win) and is_file(vim.api.nvim_win_get_buf(win)) then
      return
    end
  end
  local file = actions.landing_file(files_under(vim.fn.getcwd()), vim.v.oldfiles)
  if not file then
    return
  end
  local window = require("yggdrasil.hud.window")
  local win = window.regular()
  local blank = vim.api.nvim_win_get_buf(win)
  vim.api.nvim_win_set_buf(win, vim.fn.bufadd(file))
  window.wipe_blank_start(blank)
end

--- Loads the project's session the way persistence does, its events included, keeping the floats, in
--- a single tab and with a file in sight. Does nothing when the project has none.
function M.load()
  local file = current_file()
  if not file then
    return
  end
  local persistence = require("persistence")
  local script = vim.fn.tempname() .. ".vim"
  vim.fn.writefile(actions.keep_floats(actions.one_tab(vim.fn.readfile(file))), script)
  persistence.fire("LoadPre")
  vim.cmd("silent! source " .. vim.fn.fnameescape(script))
  vim.v.this_session = file
  land()
  persistence.fire("LoadPost")
  vim.fn.delete(script)
end

return M
