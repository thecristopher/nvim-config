-- Jira response normalization and metrics, independent of transport and rendering.
local M = {}

local function text(value, fallback)
  return type(value) == "string" and value:gsub("[%c]", " ") or fallback
end

--- Builds a read only search for the signed in user's unfinished work.
---@param token? string
---@return table
function M.query(token)
  return {
    jql = "assignee = currentUser() AND statusCategory != Done ORDER BY priority DESC, updated DESC",
    fields = { "summary", "status", "priority", "project", "duedate", "updated" },
    maxResults = 100,
    nextPageToken = token,
  }
end

--- Copies only the fields needed by the HUD, excluding unrelated issue data.
---@param raw table
---@return table?
function M.issue(raw)
  if type(raw) ~= "table" or type(raw.key) ~= "string" or not raw.key:match("^[%w_]+%-%d+$") then
    return
  end
  local f = type(raw.fields) == "table" and raw.fields or {}
  local status = type(f.status) == "table" and f.status or {}
  return {
    key = raw.key,
    summary = text(f.summary, "Untitled issue"),
    project = raw.key:match("^([%w_]+)%-"),
    status = text(status.name, "Unknown"),
    category = type(status.statusCategory) == "table" and status.statusCategory.key or "new",
    due = type(f.duedate) == "string" and f.duedate or nil,
    updated = type(f.updated) == "string" and f.updated or nil,
    priority = type(f.priority) == "table" and text(f.priority.name, "") or "",
  }
end

--- Counts unfinished issues and calendar overdue dates without double counting.
---@param issues table[]
---@param today string YYYY-MM-DD in local time
---@return table
function M.metrics(issues, today)
  local counts = { pending = 0, active = 0, overdue = 0, projects = {} }
  for _, issue in ipairs(issues) do
    if issue.category ~= "done" then
      counts.pending = counts.pending + 1
      counts.active = counts.active + (issue.category == "indeterminate" and 1 or 0)
      counts.overdue = counts.overdue + (issue.due and issue.due < today and 1 or 0)
      local key = issue.project or "Unknown"
      counts.projects[key] = (counts.projects[key] or 0) + 1
    end
  end
  return counts
end

--- Returns validated connection settings from explicit config or Claude's local helper.
---@param config? table
---@param helper? string
---@return table?
function M.connection(config, helper)
  local cfg = vim.deepcopy(config or {})
  for field, constant in pairs({ site = "SITE", email = "EMAIL", service = "SERVICE" }) do
    cfg[field] = cfg[field] or (helper or ""):match("\n" .. constant .. '="([^"\r\n]+)"')
  end
  if type(cfg.site) ~= "string" or not cfg.site:match("^https://[%w.-]+/?$") then
    return
  end
  if type(cfg.email) ~= "string" or cfg.email == "" or type(cfg.service) ~= "string" then
    return
  end
  cfg.site = cfg.site:gsub("/$", "")
  return cfg
end

return M
