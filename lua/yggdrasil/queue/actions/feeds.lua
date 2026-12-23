-- What the queue asks Jira and GitHub, and how their answers read. Pure logic only.
local asks = require("yggdrasil.queue.actions.asks")
local document = require("yggdrasil.jira.actions.document")
local epoch = require("yggdrasil.queue.actions").epoch

local M = {}

M.MENTION_DAYS = 7
M.ASK_LENGTH = 160

M.PULLS_QUERY =
  [[query { viewer { pullRequests(states: OPEN, first: 50, orderBy: {field: UPDATED_AT, direction: DESC}) { nodes {
  number title url isDraft headRefName reviewDecision updatedAt repository { nameWithOwner }
  commits(last: 1) { nodes { commit { statusCheckRollup { state } } } }
} } } }]]

--- The search for the team's tickets nobody took yet.
---@param team_jql string the clause that means "our team"
---@return table
function M.board_query(team_jql)
  return {
    jql = ('(%s) AND statusCategory = "To Do" AND assignee IS EMPTY ORDER BY priority DESC, created ASC'):format(
      team_jql
    ),
    fields = { "summary", "status", "priority", "project", "duedate", "updated" },
    maxResults = 50,
  }
end

--- The search for open tickets whose comments name an account lately. Jira indexes a mention by its
--- account id, and the comments come along so no ticket needs a second request.
---@param account string
---@return table
function M.mentions_query(account)
  return {
    jql = ('comment ~ "%s" AND statusCategory != Done AND updated >= -%dd ORDER BY updated DESC'):format(
      account,
      M.MENTION_DAYS
    ),
    fields = { "summary", "priority", "comment", "assignee" },
    maxResults = 50,
  }
end

local function clip(text)
  if vim.fn.strchars(text) <= M.ASK_LENGTH then
    return text
  end
  return vim.fn.strcharpart(text, 0, M.ASK_LENGTH - 1) .. "…"
end

local function mention_in(comment, account)
  local found = asks.of(comment.body, account)
  if not found then
    return nil
  end
  local author = comment.author.displayName or "Someone"
  return {
    comment = comment.id,
    author = author,
    bot = author:match("^svc%-") ~= nil or comment.author.accountType == "app",
    review = found.review,
    ask = clip(found.ask),
    text = document.lines(comment.body),
    at = epoch(comment.created),
  }
end

--- The last thing a ticket asks of an account, nil once the account commented after it. Being named is
--- not enough, and a robot's reminder only counts on a ticket assigned to the account.
---@param raw table an issue with its comments, as the search returns it
---@param account string
---@param since integer epoch, older mentions are history
---@return table|nil
function M.mention(raw, account, since)
  local fields = type(raw.fields) == "table" and raw.fields or {}
  local comments = type(fields.comment) == "table" and fields.comment.comments or {}
  local open
  for _, comment in ipairs(comments) do
    if type(comment.author) == "table" then
      if comment.author.accountId == account then
        open = nil
      else
        open = mention_in(comment, account) or open
      end
    end
  end
  if not open or (open.at or 0) < since then
    return nil
  end
  local assignee = type(fields.assignee) == "table" and fields.assignee.accountId or nil
  if open.bot and assignee ~= account then
    return nil
  end
  open.key = raw.key
  open.summary = type(fields.summary) == "string" and fields.summary or ""
  open.priority = type(fields.priority) == "table" and fields.priority.name or nil
  return open
end

--- The mentions still waiting, without the ones you said need no answer. It goes by comment, so a new
--- question on the same ticket shows up again.
---@param mentions table[]
---@param dismissed table<string, integer> when each comment was dismissed, by its id
---@return table[]
function M.waiting(mentions, dismissed)
  return vim.tbl_filter(function(mention)
    return dismissed[tostring(mention.comment)] == nil
  end, mentions)
end

--- Adds a comment to the dismissed ones and forgets those too old to be read as mentions again.
---@param dismissed table<string, integer>
---@param comment string
---@param now integer epoch
---@return table<string, integer>
function M.dismiss(dismissed, comment, now)
  local kept = { [tostring(comment)] = now }
  for id, at in pairs(dismissed) do
    if id ~= tostring(comment) and now - at <= M.MENTION_DAYS * 86400 then
      kept[id] = at
    end
  end
  return kept
end

local CI = { FAILURE = "failed", ERROR = "failed", SUCCESS = "passed", PENDING = "running" }

local function text(value)
  return type(value) == "string" and value or nil
end

--- Your open PRs from the answer to M.PULLS_QUERY, nil when it is not one.
---@param stdout string|nil
---@return table[]|nil
function M.pulls(stdout)
  local ok, data =
    pcall(vim.json.decode, stdout or "", { luanil = { object = true, array = true } })
  local nodes = ok and vim.tbl_get(data, "data", "viewer", "pullRequests", "nodes")
  if type(nodes) ~= "table" then
    return nil
  end
  return vim.tbl_map(function(pr)
    local state = vim.tbl_get(pr, "commits", "nodes", 1, "commit", "statusCheckRollup", "state")
    return {
      number = pr.number,
      title = pr.title,
      url = pr.url,
      draft = pr.isDraft == true,
      branch = pr.headRefName,
      review = pr.reviewDecision,
      updated = pr.updatedAt,
      repo = pr.repository.nameWithOwner,
      ci = CI[state],
    }
  end, nodes)
end

--- The tickets whose analysis waits on approval, from the file the desk's session leaves.
---@param raw any the decoded file
---@return table<string, boolean>
function M.ready(raw)
  local ready = {}
  for _, analysis in ipairs(type(raw) == "table" and raw or {}) do
    if type(analysis) == "table" and analysis.status == "ready" and analysis.stale ~= true then
      local key = text(analysis.key)
      if key then
        ready[key] = true
      end
    end
  end
  return ready
end

return M
