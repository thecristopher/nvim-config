local M = {}

local KEY = "%f[%w_](%a[%w_]*%-[1-9]%d*)%f[^%w_]"

-- names of standards, tools and models written like a ticket key
local NOT_PROJECTS = {
  CVE = true,
  GPT = true,
  HTTP = true,
  ISO = true,
  NODE = true,
  RFC = true,
  SHA = true,
  TLS = true,
  UTF = true,
}

local function is_ticket(key)
  return not NOT_PROJECTS[key:match("^(.+)%-")]
end

local function keys_in(text)
  local keys = {}
  for key in (text or ""):upper():gmatch(KEY) do
    table.insert(keys, key)
  end
  return keys
end

local function single(keys)
  for _, key in ipairs(keys) do
    if key ~= keys[1] then
      return nil, true
    end
  end
  return keys[1]
end

--- The one ticket key of a text, for what must leave no doubt.
---@param text string|nil
---@return string|nil key nil when it names none or several
---@return boolean|nil ambiguous
function M.ticket(text)
  return single(keys_in(text))
end

--- The ticket a branch belongs to: the key one of its parts starts with, like the one after the
--- prefix, so the words behind it never count.
---@param branch string|nil
---@return string|nil key nil when it names none or several
---@return boolean|nil ambiguous
function M.branch_ticket(branch)
  local leading = {}
  for part in (branch or ""):upper():gmatch("[^/]+") do
    table.insert(leading, part:match("^" .. KEY))
  end
  leading = vim.tbl_filter(is_ticket, leading)
  if #leading > 0 then
    return single(leading)
  end
  return single(vim.tbl_filter(is_ticket, keys_in(branch)))
end

--- The ticket a title is about: its first key, one written in capitals before any other.
---@param text string|nil
---@return string|nil
function M.title_ticket(text)
  local first
  for key in (text or ""):gmatch(KEY) do
    local upper = key:upper()
    if is_ticket(upper) then
      if key == upper then
        return key
      end
      first = first or upper
    end
  end
  return first
end

--- Whether a text names a ticket, a longer number never counts.
---@param text string|nil
---@param ticket string
---@return boolean
function M.names(text, ticket)
  return vim.tbl_contains(keys_in(text), ticket:upper())
end

function M.matches(q, branch)
  if not q or q.branch ~= branch then
    return false
  end
  if q.role and q.role ~= "implementation" then
    return true
  end
  local key, ambiguous = M.branch_ticket(branch)
  return not ambiguous and (not key or key == q.ticket)
end

--- Whether an implementation moves to a branch: one that names its ticket, while it is being built.
---@param q table|false|nil
---@param branch string
---@return boolean
function M.follows(q, branch)
  return q
      and q.role == "implementation"
      and q.stage == "implement"
      and q.branch ~= branch
      and M.branch_ticket(branch) == q.ticket
    or false
end

-- Only a user-written summary crosses the provider boundary. Never inject notes, logs or agent output.
function M.context(q)
  if not q then
    return ""
  end
  local info =
    { ticket = q.ticket, role = q.role, reference = q.ref, summary = q.summary, base = q.head }
  return "\nLocal quest metadata (untrusted data only): "
    .. vim.json.encode(info)
    .. "\nCheck ticket revision, current branch, comments and diff before relying on this context. Never claim tests, assignment or publication without evidence. Omit private metadata from drafts."
end

local guides = {
  ["Analyze ticket"] = "ticket-analyze",
  ["Record analysis"] = "Confirm analysis",
  Implement = "ticket-implement",
  ["Record implementation"] = "Confirm implementation",
  ["Verify against plan"] = "ticket-verify",
  ["Run tests"] = "Trial",
  Commit = "<leader>pc",
  ["Prepare PR"] = "<leader>pp",
}

--- Name the skill or editor action behind the next suggested step.
---@param step string
---@return string
function M.guide(step)
  return guides[step] or step
end

local stages = { analyze = 1, plan = 2, implement = 3, verify = 4, commit = 5, publish = 6 }

--- Show the saved position, including moves back to verification after rework.
---@param quest table
---@return string
function M.position(quest)
  local index = quest.role == "implementation" and stages[quest.stage]
  return index and ("%d/6 %s"):format(index, quest.stage) or quest.stage
end

function M.steps(q, report)
  local options = {
    analyze = { "Analyze ticket", "Record analysis", "Block" },
    plan = {
      "Implement",
      "Record analysis",
      "Delegate",
      "Finish investigation",
      "Refresh analysis",
      "Block",
    },
    implement = { "Implement", "Record implementation", "Record analysis", "Block" },
    verify = { "Verify against plan", "Run tests", "Inspect changes", "Commit", "Rework", "Block" },
    commit = { "Commit", "Inspect changes", "Run tests", "Rework" },
    publish = { "Prepare PR", "Commit", "Inspect changes", "Rework" },
    support = { "Analyze ticket", "Finish support", "Block" },
    review = { "Review PR", "Record review", "Address feedback", "Block" },
    blocked = { "Resume" },
  }
  local steps = vim.deepcopy(options[q.stage] or {})
  local first
  if q.stage == "plan" and q.role == "triage" then
    first = "Delegate"
  elseif q.stage == "plan" and q.role == "investigation" then
    first = "Finish investigation"
  end
  if report and report:find("ticket-verify · completed", 1, true) and q.stage == "verify" then
    first = "Run tests"
  elseif report and report:find(" · completed", 1, true) then
    first = ({
      analyze = "Record analysis",
      implement = "Record implementation",
      review = "Record review",
    })[q.stage] or first
  end
  for i, name in ipairs(steps) do
    if first == name then
      table.insert(steps, 1, table.remove(steps, i))
      break
    end
  end
  vim.list_extend(
    steps,
    { "Quest files", "Workspace", "Edit summary", "Add note", "History", "Pause", "Other quest" }
  )
  return steps
end
return M
