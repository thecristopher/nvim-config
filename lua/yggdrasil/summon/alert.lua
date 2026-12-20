-- When Claude stops to ask, the editor says so wherever you are: a notification in the franchise's
-- words, unless Claude's panel already has your eyes. <leader>acp jumps straight to its prompt.
local M = {}

local function panel_focused()
  local win = require("yggdrasil.claude_panel").window()
  return win ~= nil and win == vim.api.nvim_get_current_win()
end

--- Announces that Claude waits for an answer.
---@param event table the PermissionRequest
function M.waiting(event)
  if panel_focused() then
    return
  end
  local franchise = require("yggdrasil.franchise")
  local message = franchise.line("summon.waiting")
  if event.tool then
    message = ("%s (%s)"):format(message, event.tool)
  end
  vim.notify(message, vim.log.levels.WARN, {
    title = require("yggdrasil.skin").title(franchise.line("summon.menu")),
  })
end

--- Puts the cursor in Claude's prompt, from any window.
function M.answer()
  local win = require("yggdrasil.claude_panel").window()
  if not win then
    return vim.cmd("ClaudeCodeFocus")
  end
  vim.api.nvim_set_current_win(win)
  vim.cmd.startinsert()
end

return M
