-- How Claude's panel comes and goes: the menu a fresh summoning offers, the command each choice
-- runs, and the width the panel slides through as it opens or leaves. Pure logic only,
-- core/summon/ritual.lua plays it.
local M = {}

-- how long the panel takes to slide in and out
M.OPEN_MS = 260
M.CLOSE_MS = 200

-- what a fresh summoning offers, each choice a line key and the arguments claude starts with
M.CHOICES = {
  { key = "summon.new", args = "" },
  { key = "summon.continue", args = "--continue" },
  { key = "summon.resume", args = "--resume" },
  { key = "summon.plan", args = "--permission-mode plan" },
}

--- The command a choice runs.
---@param args string
---@return string
function M.command(args)
  if args == "" then
    return "ClaudeCode"
  end
  return "ClaudeCode " .. args
end

--- The width the panel has at a point of its slide.
---@param target integer the width it settles on
---@param t number 0 to 1, eased
---@param opening boolean
---@return integer
function M.width_at(target, t, opening)
  local share = opening and t or 1 - t
  return math.max(1, math.floor(target * share + 0.5))
end

return M
