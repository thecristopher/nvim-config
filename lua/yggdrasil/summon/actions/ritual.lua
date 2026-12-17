-- How Claude's panel comes and goes: the menu a fresh summoning offers, the command each choice
-- runs, and how much of the panel the cover still hides as it opens or leaves. Pure logic only,
-- yggdrasil/summon/ritual.lua plays it.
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

-- how the panel shows up: beside the code as a copilot, or with the whole editor as an agent
M.LAYOUTS = { "copilot", "agent" }

--- The layout saved in state, copilot when nothing valid was saved.
---@param text string|nil the state file's first line
---@return "copilot"|"agent"
function M.layout(text)
  if text == "agent" then
    return "agent"
  end
  return "copilot"
end

--- The other layout, the one the menu's last row switches to.
---@param layout "copilot"|"agent"
---@return "copilot"|"agent"
function M.flip(layout)
  return layout == "agent" and "copilot" or "agent"
end

--- What the summoning menu offers: every way to start Claude, then a row that switches the layout
--- it opens with, worded by the layout in use.
---@param layout "copilot"|"agent"
---@return { key: string, args?: string, flip?: boolean }[]
function M.menu(layout)
  local rows = vim.deepcopy(M.CHOICES)
  table.insert(rows, { key = "summon.layout_" .. layout, flip = true })
  return rows
end

--- The command a choice runs.
---@param args string
---@return string
function M.command(args)
  if args == "" then
    return "ClaudeCode"
  end
  return "ClaudeCode " .. args
end

--- Columns the cover still hides at a point of the slide. The panel keeps its width the whole time
--- (a resize per frame would make Claude's terminal lay itself out again on every one), only the
--- cover over it moves.
---@param width integer the panel's width
---@param t number 0 to 1, eased
---@param opening boolean
---@return integer columns covered, 0 once nothing is
function M.covered_at(width, t, opening)
  local share = opening and 1 - t or t
  return math.min(width, math.max(0, math.floor(width * share + 0.5)))
end

return M
