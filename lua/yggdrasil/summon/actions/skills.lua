-- The skills the week's character keeps an eye on: when Claude finishes a turn that ran one, she
-- speaks up about what came out of it (the ticket, its priority, who should take it, a review's
-- verdict) and it counts toward her approval. Pure logic only, yggdrasil/summon calls it.
local M = {}

-- each skill the character reacts to, the moment she says when it is done and whether that needs
-- files changed, so a plan waiting for a yes is not yet an implementation
M.SKILLS = {
  ["ticket-analyze"] = { moment = "ticket_analyzed" },
  ["ticket-implement"] = { moment = "ticket_implemented", needs_edits = true },
  ["pr-review"] = { moment = "pr_reviewed" },
}

-- Jira's priority names, the ones a ticket analysis recommends from
local PRIORITIES = {
  highest = true,
  high = true,
  medium = true,
  low = true,
  lowest = true,
  blocker = true,
  critical = true,
  major = true,
  minor = true,
  trivial = true,
}

-- a review's verdict as the skill writes it, checked in this order, and how she says it
local VERDICTS = {
  { pattern = "request changes", said = "changes requested" },
  { pattern = "approve", said = "approved" },
  { pattern = "comment", said = "comments only" },
}

---The name of a skill without the plugin it comes from, like "ticket-analyze".
---@param skill string|nil like "ticket-analyze" or "anthropic-skills:pdf"
---@return string|nil
function M.name(skill)
  if type(skill) ~= "string" or skill == "" then
    return nil
  end
  return skill:match("([^:]+)$")
end

---The first Jira key in a text, like SPLT-2621.
---@param text string|nil
---@return string|nil
function M.ticket(text)
  if type(text) ~= "string" then
    return nil
  end
  return text:match("%f[%w](%u[%u%d]+%-%d+)%f[^%w%-]")
end

---The pull request number in a link, a #number or a bare number.
---@param text string|nil
---@return string|nil
function M.pr_number(text)
  if type(text) ~= "string" then
    return nil
  end
  return text:match("/pull/(%d+)") or text:match("#(%d+)") or text:match("^%s*(%d+)%s*$")
end

---The body of a markdown section, from its heading to the next heading.
---@param text string|nil
---@param heading string like "Priority"
---@return string|nil
function M.section(text, heading)
  if type(text) ~= "string" then
    return nil
  end
  local body = ("\n" .. text):match("\n#+%s*" .. vim.pesc(heading) .. "%s*\n(.*)")
  if not body then
    return nil
  end
  return body:match("^(.-)\n#") or body
end

---The priority an analysis recommends, the first one named after "recommend", lowercase.
---@param reply string|nil
---@return string|nil
function M.priority(reply)
  local body = M.section(reply, "Priority")
  if not body then
    return nil
  end
  local after = body:match("[Rr]ecommend(.*)") or body
  for word in after:gmatch("%a+") do
    if PRIORITIES[word:lower()] then
      return word:lower()
    end
  end
  return nil
end

---The first name of the main developer an analysis recommends.
---@param reply string|nil
---@return string|nil
function M.developer(reply)
  local body = M.section(reply, "Recommended developer")
  if not body then
    return nil
  end
  return body:match("[Mm]ain[^:\n]*:[%s%*_]*(%u%a+)")
end

---A review's verdict as she says it.
---@param reply string|nil
---@return string|nil
function M.verdict(reply)
  if type(reply) ~= "string" then
    return nil
  end
  local lower = reply:lower()
  for _, verdict in ipairs(VERDICTS) do
    if lower:find(verdict.pattern, 1, true) then
      return verdict.said
    end
  end
  return nil
end

local function files_said(count)
  if count == 1 then
    return "one file"
  end
  return ("%d files"):format(count)
end

-- what each skill's moment can tell, read from its arguments, its reply and the turn
local CONTEXT = {
  ["ticket-analyze"] = function(run, reply)
    return {
      ticket = M.ticket(run.args) or M.ticket(reply),
      priority = M.priority(reply),
      developer = M.developer(reply),
    }
  end,
  ["ticket-implement"] = function(run, _, turn)
    return { ticket = M.ticket(run.args), files = files_said(#turn.files) }
  end,
  ["pr-review"] = function(run, reply)
    return { number = M.pr_number(run.args), verdict = M.verdict(reply) }
  end,
}

---The moment a finished turn says for the skill it ran, with what came out of it, nil when the
---skill is not one she follows, was already told, or its work is not done yet.
---@param run { name: string, args?: string, done?: boolean }|nil the skill this session ran last
---@param turn { files: string[], edits: integer, failed: boolean }|nil the turn that just ended
---@param reply string|nil what Claude answered at the end of the turn
---@return { moment: string, vars: table<string, string> }|nil
function M.outcome(run, turn, reply)
  if not (run and turn) or run.done or turn.failed then
    return nil
  end
  local skill = M.SKILLS[run.name]
  if not skill then
    return nil
  end
  if skill.needs_edits and turn.edits == 0 then
    return nil
  end
  return { moment = skill.moment, vars = CONTEXT[run.name](run, reply, turn) }
end

return M
