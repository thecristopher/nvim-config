-- Claude's task list as a boss fight, played through yggdrasil/boss: each TodoWrite that moves the list
-- plays one step of it over the code you are looking at (never Claude's own panel, where the bar
-- does not show), and the last task done fells the boss. The fight's name is the lore's own.
local actions = require("yggdrasil.summon.actions.quest")

local M = {}

-- the buffer of code nearest to hand: the current one, or the last file window when Claude's panel
-- has focus
local function code_buffer()
  local current = vim.api.nvim_get_current_buf()
  if vim.bo[current].buftype == "" then
    return current
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "" and vim.api.nvim_win_get_config(win).relative == "" then
      return buf
    end
  end
  return nil
end

--- Plays the step a task list moved, if any.
---@param event table
---@param before table the state before the event
---@param after table the state after it
function M.on_event(event, before, after)
  if event.tool ~= "TodoWrite" or event.hook ~= "PostToolUse" then
    return
  end
  local step = actions.step(before.todos, after.todos)
  local buf = code_buffer()
  if not step or not buf or vim.g.yggdrasil_boss == false then
    return
  end
  require("yggdrasil.boss").moment(buf, {
    name = require("yggdrasil.franchise").line("summon.quest"),
    from = step.from,
    to = step.to,
    peak = step.peak,
  })
end

return M
