-- What a row of the queue says before you act on it: what is asked of you, what you can do about it,
-- and the ticket or PR behind it. Pure logic only.
local document = require("yggdrasil.jira.actions.document")
local ago = require("yggdrasil.hud.actions").ago
local queue = require("yggdrasil.queue.actions")

local M = {}

M.WIDTH = 92
-- steps answer to one digit, the ones past it only to Enter on their line
M.LAST_KEY = 9
-- the ask is shown whole up to here, the rest only sets the scene
local ASK_LINES, ABOUT_LINES, COMMENT_LINES, COMMENTS = 24, 14, 3, 3

M.PULL_FIELDS =
  "number,title,author,body,additions,deletions,changedFiles,baseRefName,latestReviews,statusCheckRollup"

local function field(value, key)
  local found = type(value) == "table" and value[key] or nil
  return type(found) == "string" and found or nil
end

--- The ticket and its latest comments, from Jira's answer.
---@param raw any
---@param account string|nil whose ticket counts as yours
---@return table|nil
function M.ticket(raw, account)
  local fields = type(raw) == "table" and raw.fields
  if type(fields) ~= "table" then
    return nil
  end
  local comments = {}
  for _, comment in ipairs(vim.tbl_get(fields, "comment", "comments") or {}) do
    table.insert(comments, {
      id = comment.id,
      author = field(comment.author, "displayName") or "Someone",
      at = queue.epoch(comment.created),
      lines = document.lines(comment.body),
    })
  end
  return {
    summary = field(fields, "summary"),
    status = field(fields.status, "name"),
    priority = field(fields.priority, "name"),
    due = field(fields, "duedate"),
    assignee = field(fields.assignee, "displayName"),
    mine = account ~= nil and field(fields.assignee, "accountId") == account,
    reporter = field(fields.reporter, "displayName"),
    about = document.lines(fields.description),
    comments = comments,
  }
end

--- A PR as the brief tells it, from `gh pr view`'s answer.
---@param stdout string|nil
---@return table|nil
function M.pull(stdout)
  local ok, raw = pcall(vim.json.decode, stdout or "", { luanil = { object = true, array = true } })
  if not ok or type(raw) ~= "table" or not raw.number then
    return nil
  end
  local failed, changes = {}, {}
  for _, check in ipairs(raw.statusCheckRollup or {}) do
    local result = check.conclusion or check.state
    if result == "FAILURE" or result == "ERROR" or result == "TIMED_OUT" then
      table.insert(failed, check.name or check.context)
    end
  end
  for _, review in ipairs(raw.latestReviews or {}) do
    if review.state == "CHANGES_REQUESTED" then
      table.insert(changes, { author = field(review.author, "login"), text = review.body or "" })
    end
  end
  return {
    number = raw.number,
    title = raw.title,
    author = field(raw.author, "login"),
    base = raw.baseRefName,
    size = ("+%d -%d in %d files"):format(
      raw.additions or 0,
      raw.deletions or 0,
      raw.changedFiles or 0
    ),
    about = vim.split((raw.body or ""):gsub("\r", ""):gsub("<!%-%-.-%-%->", ""), "\n"),
    failed = failed,
    changes = changes,
  }
end

--- Cuts a line between words so none is wider than the brief.
---@param text string
---@param width integer
---@return string[]
function M.wrap(text, width)
  local lines, line = {}, ""
  for word in text:gmatch("%S+") do
    local joined = line == "" and word or line .. " " .. word
    if vim.api.nvim_strwidth(joined) > width and line ~= "" then
      table.insert(lines, line)
      joined = word
    end
    -- an address longer than the brief is cut too
    while vim.api.nvim_strwidth(joined) > width do
      table.insert(lines, vim.fn.strcharpart(joined, 0, width))
      joined = vim.fn.strcharpart(joined, width)
    end
    line = joined
  end
  if line ~= "" then
    table.insert(lines, line)
  end
  return lines
end

local function age(at, now)
  return at and ", " .. ago(math.max(0, now - at)) or ""
end

---@class BriefPage
---@field lines string[]
---@field heads integer[] rows of the headings, from 1
---@field steps table<integer, integer> the step each row offers

local function heading(page, text)
  if #page.lines > 0 then
    table.insert(page.lines, "")
  end
  table.insert(page.lines, " " .. text)
  table.insert(page.heads, #page.lines)
end

-- adds text wrapped and indented, at most `limit` rows of it, saying so when it was cut
local function write(page, texts, limit)
  local rows = {}
  for _, text in ipairs(texts) do
    vim.list_extend(rows, M.wrap(text, M.WIDTH - 6))
  end
  for index = 1, math.min(#rows, limit) do
    local cut = index == limit and #rows > limit
    table.insert(page.lines, "   " .. rows[index] .. (cut and " …" or ""))
  end
end

local function ask(page, row, known, now)
  local mention = row.mention
  if mention then
    heading(page, ("%s asks you%s"):format(mention.author, age(mention.at, now)))
    write(page, mention.text, ASK_LINES)
  end
  for _, change in ipairs(known.pull and known.pull.changes or {}) do
    heading(page, ("%s wants changes"):format(change.author or "The reviewer"))
    write(
      page,
      { change.text ~= "" and change.text or "Written on the lines of the PR" },
      ASK_LINES
    )
  end
  local reasons = vim.tbl_filter(function(why)
    return not (mention and why:find(mention.ask, 1, true))
  end, row.why)
  if #reasons > 0 then
    heading(page, mention and "Also" or "Why it is here")
    write(page, reasons, ASK_LINES)
  end
  if known.pull and #known.pull.failed > 0 then
    write(page, { "Failed: " .. table.concat(known.pull.failed, ", ") }, COMMENT_LINES)
  end
end

local function steps(page, names)
  heading(page, "What you can do")
  for index, name in ipairs(names) do
    table.insert(
      page.lines,
      ("   %s  %s"):format(index == 1 and "Enter" or ("  %d  "):format(index), name)
    )
    page.steps[#page.lines] = index
  end
end

local function pull(page, pr)
  heading(page, ("PR #%d · %s"):format(pr.number, pr.title))
  write(page, { ("By %s, into %s, %s"):format(pr.author or "someone", pr.base, pr.size) }, 1)
  write(page, pr.about, ABOUT_LINES)
end

local function ticket(page, issue, mention, now)
  heading(page, "The ticket")
  local facts = { issue.status, issue.priority and vim.trim(issue.priority) }
  table.insert(facts, issue.mine and "yours" or issue.assignee or "nobody has it")
  if issue.reporter then
    table.insert(facts, "reported by " .. issue.reporter)
  end
  if issue.due then
    table.insert(facts, "due " .. issue.due)
  end
  write(page, { table.concat(facts, " · ") }, 2)
  write(page, #issue.about > 0 and issue.about or { "It has no description" }, ABOUT_LINES)
  local told = 0
  for index = #issue.comments, 1, -1 do
    local comment = issue.comments[index]
    if told < COMMENTS and not (mention and comment.id == mention.comment) then
      told = told + 1
      heading(page, comment.author .. age(comment.at, now))
      write(page, comment.lines, COMMENT_LINES)
    end
  end
end

--- The keys under the brief. Steps with a short name are all told, so a choice never looks like the
--- only one, and the rest are counted.
---@param choices { name: string, short?: string }[] the next one first
---@return string
function M.footer(choices)
  local first = choices[1].short or choices[1].name:gsub(",.*", ""):lower()
  local keys, index = { "Enter " .. first }, 2
  while choices[1].short and choices[index] and choices[index].short and index <= M.LAST_KEY do
    table.insert(keys, ("%d %s"):format(index, choices[index].short))
    index = index + 1
  end
  local last = math.min(#choices, M.LAST_KEY)
  if index == last then
    table.insert(keys, index .. " more")
  elseif index < last then
    table.insert(keys, ("%d-%d more"):format(index, last))
  end
  return table.concat(vim.list_extend(keys, { "j k scroll", "q back" }), " · ")
end

--- The whole brief. What is not known yet is named as loading, and what failed says so.
---@param row QueueRow
---@param names string[] the steps on offer, the next one first
---@param known { ticket?: table, pull?: table, loading?: boolean, problems?: string[] }
---@param now integer
---@return BriefPage
function M.page(row, names, known, now)
  local page = { lines = {}, heads = {}, steps = {} }
  local summary = known.ticket and known.ticket.summary or row.summary
  write(page, { summary }, 2)
  ask(page, row, known, now)
  steps(page, names)
  if known.pull then
    pull(page, known.pull)
  end
  if known.ticket then
    ticket(page, known.ticket, row.mention, now)
  end
  if known.loading then
    heading(page, "Reading the rest…")
  end
  for _, problem in ipairs(known.problems or {}) do
    heading(page, problem)
  end
  return page
end

return M
