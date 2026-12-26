-- The course of a ticket, from the HUD to QA: which step it is on, what each step asks Claude and
-- when Jira and GitHub say it is over. Pure logic only.
local ticket_of = require("yggdrasil.campaign.actions").branch_ticket
local is_unrelated = require("yggdrasil.git.actions").is_unrelated

local M = {}

M.CODE_REVIEW = "Code Review"
M.QA = "Ready for QA/QC"

M.PULL_FIELDS = "state,baseRefName"

---@alias QuestStage "analyze"|"implement"|"review"|"qa"

---@class QuestAnalysis
---@field mine boolean false to delegate it
---@field dir string folder its conversation belongs to
---@field session? string
---@field from? QuestFrom

---@class QuestFrom where a ticket stood when its analysis began
---@field assignee? string
---@field status string
---@field mine? boolean it was already yours

---@class QuestRecord
---@field stage QuestStage
---@field at integer epoch it reached this stage
---@field dir? string clone it is worked in
---@field origin? string folder it was started from
---@field session? string Claude's session in the clone
---@field prs? string[] addresses of its pull requests
---@field base? string branch the merged PR went into
---@field asked? boolean Claude already has the hand off to QA in its session
---@field unmoved? boolean the PR is open but Jira refused the move to Code Review
---@field pid? integer the nvim that holds its analysis, its build or its QA hand off
---@field began? string status a build started from, while Jira still shows it
---@field analysis? QuestAnalysis

---@class QuestTicket
---@field status string
---@field category string
---@field assignee? string account id
---@field owner? string display name

local STAGES = { "analyze", "implement", "review", "qa" }
local NAMES = { analyze = "Analyze", implement = "Implement", review = "Review", qa = "QA" }

-- the statuses a new PR moves out of, so one for a release never drags a ticket back from QA
local BEFORE_REVIEW = {
  ["to-do"] = true,
  ["to do"] = true,
  planning = true,
  refined = true,
  ["in progress"] = true,
  reopened = true,
}
local PLANNABLE = { planning = true, refined = true }
local WORKABLE = { ["in progress"] = true, reopened = true }

--- What Enter does with an assigned ticket: ask who takes it, build it, or only show it.
---@param status string
---@param category string Jira's status category
---@return "choose"|"implement"|"read"
function M.entry(status, category)
  local name = status:lower()
  if WORKABLE[name] then
    return "implement"
  end
  return (category == "new" or PLANNABLE[name]) and "choose" or "read"
end

--- A ticket's place, from Jira's answer.
---@param raw any
---@return QuestTicket|nil
function M.ticket(raw)
  local fields = type(raw) == "table" and raw.fields or nil
  if type(fields) ~= "table" then
    return nil
  end
  local status = fields.status
  if type(status) ~= "table" or type(status.name) ~= "string" then
    return nil
  end
  local assignee = type(fields.assignee) == "table" and fields.assignee or {}
  return {
    status = status.name,
    category = type(status.statusCategory) == "table" and status.statusCategory.key or "new",
    assignee = assignee.accountId,
    owner = assignee.displayName,
  }
end

-- whether nobody touched a ticket since its analysis began
local function unmoved(ticket, me, from)
  local owner = from.mine and me or from.assignee
  return ticket.assignee == owner and ticket.status == from.status
end

-- whether a ticket sits in the backlog with somebody who only keeps it
local function kept_in_backlog(ticket, holders)
  return ticket.category == "new" and (holders or {})[ticket.assignee or ""] ~= nil
end

--- How an analysis ended: the ticket is yours to build, it left your hands, or it is still open. One
--- that was already yours In Progress cannot tell, so it only allows the build.
---@param ticket QuestTicket
---@param me string account id
---@param holders? table<string, string> who only keeps the backlog, by account id
---@param from? QuestFrom
---@param delegated? boolean it was never meant for you
---@return "mine"|"allowed"|"away"|nil
function M.analyzed(ticket, me, holders, from, delegated)
  local held = kept_in_backlog(ticket, holders)
  -- still where it was before the analysis took it
  local still = from ~= nil and ticket.category ~= "done" and unmoved(ticket, me, from)
  if held or (still and ticket.assignee ~= me) then
    return nil
  end
  if ticket.category == "done" or (ticket.assignee and ticket.assignee ~= me) then
    return "away"
  end
  if not delegated and ticket.assignee == me and ticket.status:lower() == "in progress" then
    return still and "allowed" or "mine"
  end
end

--- Whether an account commented after a comment. Jira numbers them in the order they were written.
---@param raw any Jira's list of comments
---@param me string account id
---@param comment string id of the comment waiting for an answer
---@return boolean
function M.answered(raw, me, comment)
  local asked = tonumber(comment) or math.huge
  for _, one in ipairs(type(raw) == "table" and raw.comments or {}) do
    local author = type(one.author) == "table" and one.author.accountId
    if author == me and (tonumber(one.id) or 0) > asked then
      return true
    end
  end
  return false
end

--- Whether QA has the ticket.
---@param ticket QuestTicket
---@param me string account id
---@return boolean
function M.handed(ticket, me)
  return ticket.status == M.QA and ticket.assignee ~= nil and ticket.assignee ~= me
end

--- Whether a ticket needs nothing more from you: QA has it or it is closed.
---@param ticket QuestTicket
---@param me string account id
---@return boolean
function M.over(ticket, me)
  return ticket.category == "done" or M.handed(ticket, me)
end

--- What a published PR does to its ticket in Jira.
---@param ticket QuestTicket
---@param me string account id
---@return "move"|"keep"|nil nil when the PR is not a step of your quest
function M.on_published(ticket, me)
  if ticket.assignee ~= me then
    return nil
  end
  if ticket.status == M.CODE_REVIEW then
    return "keep"
  end
  return BEFORE_REVIEW[ticket.status:lower()] and "move" or nil
end

--- The one transition that leads to a status.
---@param raw any Jira's list of transitions
---@param target string
---@return string|nil id nil when none or several do
function M.transition(raw, target)
  local found = {}
  for _, transition in ipairs(type(raw) == "table" and raw.transitions or {}) do
    if transition.to and transition.to.name == target and transition.isAvailable ~= false then
      table.insert(found, transition.id)
    end
  end
  return #found == 1 and found[1] or nil
end

-- one closed without merging was replaced by the others
local function standing(pulls)
  return vim.tbl_filter(function(pull)
    return pull.state ~= "CLOSED"
  end, pulls)
end

--- Where a set of PRs stands: merged once every one is, closed when none is left, else open. One
--- closed without merging does not count beside the others.
---@param pulls { state: string, base: string }[]
---@return "merged"|"closed"|"open"
function M.pulls_state(pulls)
  local left = standing(pulls)
  if #left == 0 then
    return #pulls > 0 and "closed" or "open"
  end
  for _, pull in ipairs(left) do
    if pull.state ~= "MERGED" then
      return "open"
    end
  end
  return "merged"
end

--- The branch QA waits for: staging when any PR went there, else where the first one went.
---@param pulls { state: string, base: string }[]
---@return string
function M.base_of(pulls)
  pulls = standing(pulls)
  for _, pull in ipairs(pulls) do
    if pull.base == "staging" then
      return pull.base
    end
  end
  return pulls[1] and pulls[1].base or ""
end

--- A PR's state from `gh pr view`.
---@param stdout string|nil
---@return { state: string, base: string }|nil
function M.pull(stdout)
  local ok, raw = pcall(vim.json.decode, stdout or "")
  if not ok or type(raw) ~= "table" or type(raw.state) ~= "string" then
    return nil
  end
  return { state = raw.state, base = raw.baseRefName or "" }
end

--- Adds a PR to a list once.
---@param prs string[]|nil
---@param url string
---@return string[]
function M.with_pull(prs, url)
  local list = vim.deepcopy(prs or {})
  if not vim.tbl_contains(list, url) then
    table.insert(list, url)
  end
  return list
end

--- Whether Jira took a quest somewhere else, so it stops here.
---@param key string
---@param record QuestRecord
---@param issues table[] the open tickets assigned to you
---@return boolean
function M.gone(key, record, issues)
  -- the ticket may have been somebody else's all along, going on with it asks Jira
  if record.stage == "analyze" then
    return false
  end
  for _, issue in ipairs(issues) do
    if issue.key == key then
      return record.stage == "implement"
        and issue.status ~= record.began
        and M.entry(issue.status, issue.category) == "choose"
    end
  end
  return true
end

--- Whether a build left the status it began from, so finding the ticket there again means that
--- somebody sent it back.
---@param key string
---@param record QuestRecord
---@param issues table[] the open tickets assigned to you
---@return boolean
function M.moved_on(key, record, issues)
  for _, issue in ipairs(issues) do
    if issue.key == key then
      return record.began ~= nil and issue.status ~= record.began
    end
  end
  return false
end

--- The ticket a branch names, nil when it names none or several.
---@param branch string|nil
---@return string|nil
function M.key_of(branch)
  return (ticket_of(branch))
end

-- a Claude that has not moved for this long is done or waits for you
M.QUIET_MS = 2500
-- opening its screen has pauses of its own
M.WARM_UP_MS = 8000

---@class QuestPulse
---@field tick integer
---@field since integer when it last moved
---@field born integer
---@field quiet boolean

--- Follows a terminal by its change counter.
---@param state QuestPulse|nil nil the first time
---@param tick integer
---@param now integer milliseconds
---@return QuestPulse
---@return "busy"|"quiet"|nil event only when it changes
function M.pulse(state, tick, now)
  if not state then
    return { tick = tick, since = now, born = now, quiet = false }
  end
  local next_state = vim.tbl_extend("force", state, { tick = tick })
  if tick ~= state.tick then
    next_state.since, next_state.quiet = now, false
    return next_state, state.quiet and "busy" or nil
  end
  local still = now - state.since >= M.QUIET_MS and now - state.born >= M.WARM_UP_MS
  if still and not state.quiet then
    next_state.quiet = true
    return next_state, "quiet"
  end
  return next_state
end

--- How many files of a clone still wait for a commit. The untracked ones a commit always leaves out
--- never do, and one in conflict does.
---@param entries { code: string, path: string }[]
---@return integer
function M.pending(entries)
  local count = 0
  for _, entry in ipairs(entries) do
    local left_out = entry.code == "??" and is_unrelated(entry.path)
    count = count + (left_out and 0 or 1)
  end
  return count
end

--- The branches of a ticket in a clone, the local ones or else the ones only origin has.
---@param refs string[] full names, like refs/heads/feature/map
---@param key string
---@return { name: string, remote: boolean }[]
function M.branches_of(refs, key)
  local here, there = {}, {}
  for _, ref in ipairs(refs) do
    local name = ref:match("^refs/heads/(.+)$")
    local remote = ref:match("^refs/remotes/origin/(.+)$")
    if name and M.key_of(name) == key then
      table.insert(here, { name = name, remote = false })
    elseif remote and M.key_of(remote) == key then
      table.insert(there, { name = remote, remote = true })
    end
  end
  return #here > 0 and here or there
end

---@class BranchPull
---@field state string
---@field baseRefName string
---@field headRefOid string

--- The PRs of a branch as `gh pr list` prints them.
---@param raw string|nil
---@return BranchPull[]|nil nil when it is no list
function M.branch_pulls(raw)
  local ok, pulls = pcall(vim.json.decode, raw or "")
  return ok and type(pulls) == "table" and vim.islist(pulls) and pulls or nil
end

--- Whether any PR of a branch is still open, so its work goes on there.
---@param pulls BranchPull[]
---@return boolean
function M.has_open(pulls)
  for _, pull in ipairs(pulls) do
    if pull.state == "OPEN" then
      return true
    end
  end
  return false
end

--- The last commit of every PR merged into a base. A squash leaves no other trace of the branch.
---@param pulls BranchPull[]
---@param base string
---@return string[]
function M.merged_heads(pulls, base)
  local heads = {}
  for _, pull in ipairs(pulls) do
    if
      pull.state == "MERGED"
      and pull.baseRefName == base
      and type(pull.headRefOid) == "string"
    then
      table.insert(heads, pull.headRefOid)
    end
  end
  return heads
end

--- What a build needs next from the state of its clone.
---@param place { on_branch: boolean, changes: integer, ahead: integer }
---@return "commit"|"publish"|nil nil when there is nothing to take from it yet
function M.build_step(place)
  if not place.on_branch then
    return nil
  end
  if place.changes > 0 then
    return "commit"
  end
  return place.ahead > 0 and "publish" or nil
end

--- The whole course with the step it is on.
---@param stage QuestStage
---@return string
function M.trail(stage)
  local passed, parts = true, {}
  for _, name in ipairs(STAGES) do
    local here = name == stage
    passed = passed and not here
    table.insert(parts, (here and "◉ " or passed and "● " or "○ ") .. NAMES[name])
  end
  return table.concat(parts, "  ")
end

local JIRA_RULE = "Every write in Jira, comments included, goes through "
  .. "~/.claude/skills/ticket-analyze/scripts/jira_rest.sh so it shows as mine. "
  .. "Never use the Atlassian MCP to write."

local FIND_REPO = "Nobody knows yet which repository it lives in: find that out first, and leave the "
  .. "main one in the ticket's title at the hand off, the editor opens that clone."

--- What the analysis asks Claude.
---@param key string
---@param mine boolean false to delegate it
---@return string
function M.analyze_prompt(key, mine)
  local who = mine
      and 'This one is mine: follow "Taking it yourself". Do not start the implementation, the editor opens the repository and starts it once the ticket is In Progress. Close with what was done, without telling me to change branches or run a command: this tab goes on by itself.'
    or "This one is to delegate: recommend who on the team takes it, never me, and hand it off to them after my yes."
  return ("/ticket-analyze %s %s %s %s"):format(key, FIND_REPO, who, JIRA_RULE)
end

--- What a Claude whose editor closed is told. It never counts as an answer to what it had asked.
---@param more? string
---@return string
function M.continue_prompt(more)
  local text = "The editor closed and this conversation is open again. If your work was finished say so "
    .. "in one line and change nothing, otherwise go on where you stopped. This is not a yes to anything "
    .. "you asked me, a yes I gave before still counts."
  return more and text .. " " .. more or text
end

--- Where the clone of a ticket stands, told to Claude.
---@param place { branch: string, base?: string, merged?: string[] } base is set when the clone was just updated on it
---@return string
function M.where(place)
  if not place.base then
    return ("The clone is already on %s, continue there."):format(place.branch)
  end
  local fresh = ("The clone is on %s, just pulled. Create the ticket's branch from there unless the plan names another base."):format(
    place.base
  )
  if not place.merged then
    return fresh
  end
  return ("%s Its earlier work is already merged (%s), so do not go back to it and give the new branch another name."):format(
    fresh,
    table.concat(place.merged, ", ")
  )
end

--- What the implementation asks Claude.
---@param key string
---@param place { branch: string, base?: string }
---@return string
function M.implement_prompt(key, place)
  return ("/ticket-implement %s %s Stop at the hand back: I commit and open the PR, the editor offers both when you finish so do not list the shortcuts, and the test cases for QA wait for the merge. %s"):format(
    key,
    M.where(place),
    JIRA_RULE
  )
end

--- What the hand off to QA asks Claude.
---@param key string
---@param record QuestRecord
---@return string
function M.qa_prompt(key, record)
  local prs = table.concat(record.prs or {}, " ")
  local deploy = record.base == "staging"
      and "After my yes save the test cases, then run scripts/notify_qa.sh, which waits for the staging deploy before it comments, assigns and moves the ticket."
    or ("It went into %s and scripts/notify_qa.sh only follows staging, so ask me when QA can test it before you hand it over."):format(
      record.base or "another branch"
    )
  return table.concat({
    ("/ticket-implement %s Only steps 6 and 7. The code is done and merged in %s, do not change it."):format(
      key,
      prs
    ),
    "Show me the test cases and the comment for Guru together and ask once: my yes covers the "
      .. "Test Cases field, the comment that mentions Guru, the assignee and the move to "
      .. M.QA
      .. ".",
    deploy,
    JIRA_RULE,
  }, " ")
end

return M
