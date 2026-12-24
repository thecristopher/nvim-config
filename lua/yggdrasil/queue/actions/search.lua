-- Finding any ticket by its key or its words: what is asked to Jira and how each answer reads.
-- Pure logic only.
local read_issue = require("yggdrasil.jira.actions").issue

local M = {}

-- shorter texts would bring half of Jira, so they only look through what is already here
M.MIN_LENGTH = 3
M.LIMIT = 40

local FIELDS = { "summary", "status", "priority", "project", "duedate", "updated", "assignee" }

--- The ticket a text names as a whole, nil when it is words.
---@param text string
---@return string|nil
function M.key_of(text)
  local key = vim.trim(text):upper()
  return key:match("^%u[%w_]*%-%d+$") and key or nil
end

-- only words reach the query, so nothing typed can change what it asks
local function words(text)
  local found = {}
  for word in text:gmatch("[%w_\128-\255]+") do
    table.insert(found, word)
  end
  return found
end

--- The search for a text, nil when there is too little of it.
---@param text string
---@return table|nil
function M.query(text)
  local key = M.key_of(text)
  local jql = key and ('key = "%s"'):format(key)
  if not key then
    local found = words(text)
    if #table.concat(found) < M.MIN_LENGTH then
      return nil
    end
    jql = ('text ~ "%s*" ORDER BY updated DESC'):format(table.concat(found, "* "))
  end
  return { jql = jql, fields = FIELDS, maxResults = M.LIMIT }
end

--- A ticket as the search tells it: who has it, and where it stood when it was found.
---@param raw table Jira's issue
---@param me string|nil account id
---@param holders table<string, string> who only keeps the backlog, by account id
---@return table|nil
function M.found(raw, me, holders)
  local issue = read_issue(raw)
  if not issue then
    return nil
  end
  local assignee = type(raw.fields) == "table" and raw.fields.assignee or nil
  assignee = type(assignee) == "table" and assignee or {}
  issue.mine = me ~= nil and assignee.accountId == me
  issue.holder = holders[assignee.accountId or ""]
  issue.owner = not issue.mine and not issue.holder and assignee.displayName or nil
  issue.from = { assignee = assignee.accountId, status = issue.status }
  return issue
end

--- Who has a ticket, in a word.
---@param issue table
---@return string
function M.whose(issue)
  return issue.mine and "yours" or issue.owner or issue.holder or "nobody"
end

--- Whether every word of a text is somewhere in a ticket.
---@param issue table
---@param text string
---@return boolean
function M.matches(issue, text)
  local told = table.concat({ issue.key, issue.summary, issue.status, M.whose(issue) }, " "):lower()
  for word in text:lower():gmatch("%S+") do
    if not told:find(word, 1, true) then
      return false
    end
  end
  return true
end

--- What the list shows for a text: what is already here first, then what Jira found, each once.
---@param text string
---@param here table[]
---@param remote table[]
---@return table[]
function M.merge(text, here, remote)
  local listed, seen = {}, {}
  local function take(issue)
    if not seen[issue.key] then
      seen[issue.key] = true
      table.insert(listed, issue)
    end
  end
  for _, issue in ipairs(here) do
    if M.matches(issue, text) then
      take(issue)
    end
  end
  for _, issue in ipairs(remote) do
    take(issue)
  end
  return listed
end

return M
