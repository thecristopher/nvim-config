local skills = require("yggdrasil.summon.actions.skills")
local M = {}
local active = {}
local labels = {
  ["ticket-analyze"] = "Ticket analysis",
  ["ticket-implement"] = "Implementation",
  ["pr-review"] = "PR review",
}

---Only report explicit skill and tool events. Never include prompts or shell arguments.
---@param event table
---@param state table
function M.receive(event, state)
  local hook = event.hook
  local key = event.session or "current"
  if (hook == "SessionStart" and event.source ~= "compact") or hook == "UserPromptSubmit" then
    if active[key] then
      active[key]:done("Turn ended")
      active[key] = nil
    end
  end
  local name = skills.name(event.skill)
  if name and labels[name] and (hook == "UserPromptSubmit" or hook == "PreToolUse") then
    active[key] = require("yggdrasil.progress").start({
      id = "ygg_agent:" .. key,
      title = labels[name],
      message = skills.ticket(event.args) or name,
    })
  end
  local task = active[key]
  if not task then
    return
  end
  if hook == "StopFailure" then
    task:fail("Agent turn failed")
    active[key] = nil
  elseif hook == "Stop" or hook == "SessionEnd" then
    task:done("Agent turn ended")
    active[key] = nil
  elseif hook == "PermissionRequest" then
    task:update("Waiting for permission")
  elseif hook == "PreToolUse" or hook == "PostToolUse" then
    task:update(
      state.phase
        .. " · "
        .. (event.tool or "tool")
        .. (hook == "PostToolUse" and " finished" or "")
    )
  end
end

return M
