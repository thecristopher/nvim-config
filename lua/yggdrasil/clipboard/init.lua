-- The system clipboard inside WSL, where nvim may find no tool that reaches Windows. Every other
-- platform keeps nvim's own detection. A g:clipboard set in options_local.lua always wins.
local actions = require("yggdrasil.clipboard.actions")

local M = {}

local applied = false

-- nvim keeps the provider it found first, so one already loaded is read again
local function reload_provider()
  if vim.g.loaded_clipboard_provider == nil then
    return
  end
  vim.g.loaded_clipboard_provider = nil
  vim.cmd.runtime("autoload/provider/clipboard.vim")
end

--- The tool WSL would use right now.
---@return YggdrasilClipboardTool
function M.tool()
  return actions.choose(require("yggdrasil.platform").has, vim.env)
end

--- Hands nvim the clipboard provider for WSL, unless one was already chosen.
function M.apply()
  if vim.g.clipboard ~= nil then
    return
  end
  applied = true
  vim.g.clipboard = actions.provider(M.tool(), require("vim.ui.clipboard.osc52").copy("+"))
  reload_provider()
end

--- Tells whether g:clipboard was set by the user, so Yggdrasil leaves it alone.
---@return boolean
function M.set_by_hand()
  return vim.g.clipboard ~= nil and not applied
end

--- Waits for the first frame: looking for a program in WSL also walks the Windows folders on PATH.
function M.after_first_frame()
  vim.api.nvim_create_autocmd("UIEnter", {
    group = vim.api.nvim_create_augroup("yggdrasil_clipboard", { clear = true }),
    once = true,
    callback = vim.schedule_wrap(M.apply),
  })
end

return M
