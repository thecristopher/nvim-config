-- The character's own way of traveling, drawn between the steps of a ticket with the step that comes
-- on its sign, so a change of screen always says where you are going.
local actions = require("yggdrasil.quest.actions")

local M = {}

--- Covers the screen, changes what is behind it and opens again. With animations stilled the change
--- happens at once.
---@param title string
---@param stage QuestStage|nil the course under the title, with its step
---@param on_covered fun()
---@param on_done? fun()
function M.draw(title, stage, on_covered, on_done)
  require("yggdrasil.fog").roll(title, {
    caption = stage and actions.trail(stage) or nil,
    effect = require("yggdrasil.franchise.universe").current().travel,
    on_covered = on_covered,
    on_done = on_done,
  })
end

--- Goes into a step's Claude. A second Enter during the curtain finds the one the first opened.
---@param key string
---@param title string
---@param stage QuestStage
---@param open fun()
function M.enter(key, title, stage, open)
  M.draw(key .. " · " .. title, stage, function()
    if not require("yggdrasil.claude_panel.tab").focus(key) then
      open()
    end
  end)
end

--- Goes back where the quest began, on the HUD.
---@param origin string|nil
function M.go_home(origin)
  local repos, hud = require("yggdrasil.repos"), require("yggdrasil.hud")
  if origin and origin ~= require("yggdrasil.quest.common").here() and repos.is_repo(origin) then
    return repos.open(origin, nil, nil, function()
      hud.open()
    end)
  end
  M.draw("Back to your queue", nil, function()
    if origin and vim.fn.isdirectory(origin) == 1 then
      vim.fn.chdir(origin)
    end
    hud.open()
  end)
end

return M
