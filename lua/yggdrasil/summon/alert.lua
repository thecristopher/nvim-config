-- When Claude stops to ask, the editor says so wherever you are: a notification in the franchise's
-- words, unless you already look at the one that asks. <leader>acp jumps straight to its
-- prompt.
local sessions = require("yggdrasil.summon.actions.sessions")

local M = {}

--- Whether you are looking at the Claude in a place right now.
---@param place string|nil
---@return boolean
function M.watching(place)
  local id = sessions.tab_of(place)
  if id then
    return require("yggdrasil.claude_panel.tab").visible(id)
  end
  local win = require("yggdrasil.claude_panel").window()
  return win ~= nil and win == vim.api.nvim_get_current_win()
end

--- Announces that Claude waits for an answer.
---@param event table the PermissionRequest
function M.waiting(event)
  if M.watching(event.place) then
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

--- Puts the cursor in the prompt of the Claude that waits, going to its tab when it has one, or in
--- the panel's when none does.
function M.answer()
  local asking = require("yggdrasil.summon").waiting()
  local id = sessions.tab_of(asking and asking.place)
  if id and require("yggdrasil.claude_panel.tab").focus(id) then
    return
  end
  local win = require("yggdrasil.claude_panel").window()
  if not win then
    return vim.cmd("ClaudeCodeFocus")
  end
  vim.api.nvim_set_current_win(win)
  vim.cmd.startinsert()
end

return M
