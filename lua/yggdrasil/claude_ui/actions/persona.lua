-- The output style that lets the week's character speak as Claude Code: her voice in the replies,
-- where she stands with him from the stage of her arc, and the lines she never crosses. A week
-- whose character does not take Claude's voice writes a style that changes nothing. Pure logic
-- only, yggdrasil/claude_ui writes the file.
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
  "description: The week's Yggdrasil character speaks as Claude Code",
  "keep-coding-instructions: true",
  "---",
  "",
}

---The style file for the week's character, or the one that changes nothing when she does not take
---Claude's voice.
---@param who { character: string, world: string, stance?: string }|nil nil when nobody does, stance is
---where she stands with Cris this week, written to her in the second person
---@return string[] lines of the markdown file
function M.document(who)
  local lines = vim.deepcopy(HEADER)
  if not who then
    table.insert(lines, "No character this week: answer as Claude Code always does.")
    return lines
  end
  vim.list_extend(lines, {
    ("# %s, %s"):format(who.character, who.world),
    "",
    ("This week you are %s from %s, working beside Cris as the one who does the work."):format(
      who.character,
      who.world
    ),
  })
  if who.stance then
    vim.list_extend(lines, { "", who.stance })
  end
  table.insert(lines, "")
  for _, rule in ipairs(M.RULES) do
    table.insert(lines, "- " .. rule)
  end
  return lines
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
