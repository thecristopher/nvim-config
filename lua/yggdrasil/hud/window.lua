-- The window the HUD lives in: the options it wears, the regular window it opens in, and the
-- blank buffer an empty start leaves behind.
local M = {}

local OPTIONS = {
  number = false,
  relativenumber = false,
  cursorline = false,
  cursorcolumn = false,
  signcolumn = "no",
  foldcolumn = "0",
  list = false,
  wrap = false,
  spell = false,
  colorcolumn = "",
  statuscolumn = "",
  -- the HUD is laid out to the exact window height, so nothing may scroll it to keep a margin
  scrolloff = 0,
  sidescrolloff = 0,
}

--- Dresses a window for the HUD: no numbers, columns or scrolling margins.
---@param win integer 0 for the current one
function M.dress(win)
  for option, value in pairs(OPTIONS) do
    vim.wo[win][0][option] = value
  end
end

local function regular(win)
  return vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative == ""
end

--- A float (a notification history, a picker) cannot hold the HUD, so it opens in the window the
--- float was opened from, or the first regular window of the tab.
---@return integer
function M.regular()
  local current = vim.api.nvim_get_current_win()
  if regular(current) then
    return current
  end
  local previous = vim.fn.win_getid(vim.fn.winnr("#"))
  if previous ~= 0 and regular(previous) then
    return previous
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if regular(win) then
      return win
    end
  end
  return current
end

-- the empty buffer an empty start leaves, which would stay in the tabs as [No Name] for good
local function blank_start(buf)
  if not vim.api.nvim_buf_is_valid(buf) or not vim.bo[buf].buflisted then
    return false
  end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  return vim.api.nvim_buf_get_name(buf) == ""
    and vim.bo[buf].buftype == ""
    and not vim.bo[buf].modified
    and #lines == 1
    and lines[1] == ""
end

--- Whether a window shows nothing but the blank buffer an empty start leaves.
---@param win integer
---@return boolean
function M.blank(win)
  return blank_start(vim.api.nvim_win_get_buf(win))
end

--- Wipes the blank buffer an empty start left, once no window shows it.
---@param buf integer
function M.wipe_blank_start(buf)
  if blank_start(buf) and #vim.fn.win_findbuf(buf) == 0 then
    pcall(vim.api.nvim_buf_delete, buf, {})
  end
end

return M
