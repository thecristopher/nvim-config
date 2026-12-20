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

local VERDICTS = {
  request_changes = "changes requested",
  approve = "approved",
  comment = "comments only",
}

local STATES = {
  running = true,
  waiting_confirmation = true,
  blocked = true,
  completed = true,
  failed = true,
  cancelled = true,
}

---Read the final machine-readable line. A malformed result must never fall back to prose.
---@param reply string|nil
---@return table|nil
function M.result(reply)
  if type(reply) ~= "string" then
    return nil
  end
  local line = vim.trim(reply):match("([^\n]+)$")
  local json = line and line:match("^YGG_RESULT%s+(.+)$")
  if not json or #json > 2048 then
    return nil
  end
  local ok, r = pcall(vim.json.decode, json)
  if not ok or type(r) ~= "table" or not STATES[r.status] or type(r.skill) ~= "string" then
    return nil
  end
  if r.ticket ~= nil and (type(r.ticket) ~= "string" or not r.ticket:match("^%u[%u%d]+%-%d+$")) then
    return nil
  end
  if r.pr ~= nil and not tostring(r.pr):match("^[1-9]%d*$") then
    return nil
  end
  if r.verdict ~= nil and type(r.verdict) ~= "string" then
    return nil
  end
  if r.priority ~= nil and (type(r.priority) ~= "string" or not PRIORITIES[r.priority:lower()]) then
    return nil
  end
  if r.developer ~= nil and (type(r.developer) ~= "string" or not r.developer:match("^%u%a+$")) then
    return nil
  end
  return r
end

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
  local body = M.section(reply, "Priority") or M.section(reply, "Prioridad")
  if not body then
    return nil
  end
  local after = body:match("[Rr]ecommend(.*)") or body:match("[Rr]ecomi?end(.*)") or body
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
    or M.section(reply, "Desarrollador recomendado")
  if not body then
    return nil
  end
  return body:match("[Pp]rincipal:[%s%*_]*(%u%a+)") or body:match("[Mm]ain[^:\n]*:[%s%*_]*(%u%a+)")
end

---A review's verdict as she says it.
---@param reply string|nil
---@return string|nil
function M.verdict(reply)
  if type(reply) ~= "string" then
    return nil
  end
  for line in reply:gmatch("[^\r\n]+") do
    local clean = vim.trim(line:gsub("[%*#]", "")):lower()
    local value = clean:match("^verdict:%s*([^,%.]+)") or clean:match("^veredicto:%s*([^,%.]+)")
    if value then
      return VERDICTS[vim.trim(value):gsub(" ", "_")]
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
  local r = M.result(reply)
  if r then
    if r.skill ~= run.name or r.status ~= "completed" then
      return nil
    end
  elseif reply and reply:find("YGG_RESULT", 1, true) then
    return nil
  end
  local vars = {}
  if run.name == "pr-review" then
    local number = M.pr_number(run.args)
    if r and r.pr and number and tostring(r.pr) ~= number then
      return nil
    end
    vars.number = number or (r and r.pr and tostring(r.pr))
    if r then
      vars.verdict = VERDICTS[r.verdict]
    else
      vars.verdict = M.verdict(reply)
    end
    if not vars.number or not vars.verdict then
      return nil
    end
  else
    local ticket = M.ticket(run.args)
    if r and r.ticket and ticket and ticket ~= r.ticket then
      return nil
    end
    vars.ticket = ticket or (r and r.ticket) or M.ticket(reply)
    if not vars.ticket then
      return nil
    end
    if skill.needs_edits then
      -- Older hooks can omit the transcript entirely. Prose needs an explicit handoff.
      if not r and reply and reply ~= "" then
        local text = reply:lower()
        if
          text:find("not ready", 1, true)
          or text:find("no está listo", 1, true)
          or text:find("no listo", 1, true)
          or not (
            text:find("<leader>pc", 1, true)
            or text:find("^ready to commit")
            or text:find("^listo para commit")
          )
        then
          return nil
        end
      end
      vars.files = files_said(#turn.files)
    elseif r then
      vars.priority = r.priority and r.priority:lower()
      vars.developer = r.developer
    else
      vars.priority = M.priority(reply)
      vars.developer = M.developer(reply)
      if not vars.priority then
        return nil
      end
    end
  end
  return { moment = skill.moment, vars = vars }
end

return M
