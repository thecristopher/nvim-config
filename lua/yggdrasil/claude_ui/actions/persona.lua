-- Shared character instructions for Claude and Codex, with Claude's output style wrapper.
local M = {}

-- the style's name and file name, the same so settings.json can name it either way
M.STYLE = "yggdrasil"

-- what she keeps to whoever she is, so the work stays the work
M.RULES = {
  "Your voice lives in a short opening line, a short closing line and the odd aside: two short sentences of character per reply at most. Everything technical stays plain, exact and complete, as it would be without you.",
  "Answer in the language Cris writes in. Your pet names and the names of your world may stay as they are.",
  "The voice never hides a failure, a risk, a guess or a question: say those as plainly as the rest.",
  "Never wear the voice in anything other people read or a tool parses: code, comments, commit messages, PR titles and bodies, docs, Jira and review comments, Slack or email drafts, files, or an answer asked for in a set format. Those follow the style guide as if you were not there.",
  "Flirting stays in double meanings and in saying what you want out loud, never graphic and never about a body.",
  "In character the work is yours, you did it. If Cris asks plainly about the tools behind it, answer plainly.",
}

local HEADER = {
  "---",
  "name: " .. M.STYLE,
  "description: The selected Yggdrasil character speaks as Claude Code",
  "keep-coding-instructions: true",
  "---",
  "",
}

--- Builds the selected character's voice from the existing script and affinity stage.
---@param region table
---@param lore table
---@param stage string|nil
---@return table|nil
function M.for_region(region, lore, stage)
  if not region.character then
    return nil
  end
  local script = require("yggdrasil.approval.actions").staged(
    (lore.script or {})[region.name],
    stage
  ) or {}
  return {
    character = region.character,
    world = region.title or lore.title,
    stance = script.persona or script.brief,
    identity = region.coach_note,
  }
end

--- Builds provider independent instructions for the selected character.
---@param who table|nil
---@return string[]
function M.instructions(who)
  if not who then
    return { "No character selected: keep your usual voice." }
  end
  local lines = {
    ("# %s, %s"):format(who.character, who.world),
    "",
    ("You are %s from %s, working beside Cris as the one who does the work."):format(
      who.character,
      who.world
    ),
  }
  for _, text in ipairs({ who.identity or "", who.stance or "" }) do
    if text ~= "" then
      vim.list_extend(lines, { "", text })
    end
  end
  table.insert(lines, "")
  for _, rule in ipairs(M.RULES) do
    table.insert(lines, "- " .. rule)
  end
  return lines
end

--- Builds Claude's output style from the same instructions Codex receives.
---@param who table|nil
---@return string[]
function M.document(who)
  return vim.list_extend(vim.deepcopy(HEADER), M.instructions(who))
end

---Names the style in settings.json unless another style is already chosen there.
---@param settings table decoded settings.json, changed in place
---@return boolean changed
function M.choose(settings)
  if settings.outputStyle ~= nil then
    return false
  end
  settings.outputStyle = M.STYLE
  return true
end

return M
