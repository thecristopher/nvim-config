-- The daily standup draft: since when to look, what git and gh said about it and the text it
-- becomes. Pure logic only.
local epoch = require("yggdrasil.queue.actions").epoch

local M = {}

M.DAY_SECONDS = 24 * 60 * 60

-- one tab between fields, subjects never carry one. The whole hash tells the same commit in two clones
M.LOG_FORMAT = "%H%x09%cI%x09%s"
M.PR_FIELDS = "number,title,repository,state,url,createdAt,closedAt,updatedAt,isDraft"

-- os.date's wday: 1 is Sunday, 2 Monday, 7 Saturday. How many days back the last workday is
local DAYS_BACK = { [1] = 2, [2] = 3, [7] = 1 }

--- The last workday before a moment: Monday looks back to Friday, the weekend to Friday too.
---@param now integer epoch seconds
---@return string date as YYYY-MM-DD
function M.since(now)
  local wday = tonumber(os.date("%w", now)) + 1
  local back = DAYS_BACK[wday] or 1
  return os.date("%Y-%m-%d", now - back * M.DAY_SECONDS) --[[@as string]]
end

--- The commits of one repo, from `git log --format=` with M.LOG_FORMAT.
---@param lines string[]
---@return { sha: string, at: string, subject: string }[]
function M.parse_log(lines)
  local commits = {}
  for _, line in ipairs(lines) do
    local sha, at, subject = line:match("^(%x+)\t([^\t]+)\t(.*)$")
    if sha then
      table.insert(commits, { sha = sha, at = at, subject = subject })
    end
  end
  return commits
end

--- The day before one, so a search that counts in UTC never misses the first hours of a local day.
---@param day string YYYY-MM-DD
---@return string
function M.day_before(day)
  local y, m, d = day:match("^(%d+)-(%d+)-(%d+)$")
  local date = { year = tonumber(y), month = tonumber(m), day = tonumber(d) - 1, hour = 12 }
  local noon = os.time(date)
  return os.date("%Y-%m-%d", noon) --[[@as string]]
end

--- Joins what every clone answered by the name each one shows. Clones in folders with the same name
--- show their parent too, and a commit two clones share counts once, in the first one.
---@param reads { dir: string, commits: { sha: string, subject: string }[] }[]
---@return table<string, table[]>
function M.by_repo(reads)
  local alike, seen, found = {}, {}, {}
  for _, read in ipairs(reads) do
    local name = vim.fs.basename(read.dir)
    alike[name] = (alike[name] or 0) + 1
  end
  for _, read in ipairs(reads) do
    local name = vim.fs.basename(read.dir)
    local parent = vim.fs.basename(vim.fs.dirname(read.dir))
    local shown = alike[name] > 1 and parent .. "/" .. name or name
    found[shown] = found[shown] or {}
    for _, commit in ipairs(read.commits) do
      if not seen[commit.sha] then
        seen[commit.sha] = true
        table.insert(found[shown], commit)
      end
    end
  end
  return found
end

--- The PRs `gh search prs --json` with M.PR_FIELDS returned.
---@param stdout string|nil
---@return table[]|nil nil when it is not JSON
function M.parse_prs(stdout)
  local ok, prs = pcall(vim.json.decode, stdout or "")
  if not ok or type(prs) ~= "table" then
    return nil
  end
  return prs
end

-- gh tells its dates in UTC and the workday is local
local function day_of(stamp)
  if type(stamp) ~= "string" then
    return ""
  end
  local at = epoch(stamp)
  return at and os.date("%Y-%m-%d", at) or stamp:sub(1, 10)
end

--- The PRs touched since a local day, from a search that may bring older ones.
---@param prs table[]
---@param since string YYYY-MM-DD
---@return table[]
function M.touched(prs, since)
  return vim.tbl_filter(function(pr)
    return day_of(pr.updatedAt) >= since
  end, prs)
end

--- What happened to a PR since a day: merged, opened or only updated.
---@param pr table one entry of parse_prs
---@param since string YYYY-MM-DD
---@param merged table<string, boolean> urls gh listed as merged since that day
---@return "merged"|"opened"|"closed"|"updated"
function M.pr_deed(pr, since, merged)
  if merged[pr.url] and (not pr.closedAt or day_of(pr.closedAt) >= since) then
    return "merged"
  end
  if day_of(pr.createdAt) >= since then
    return "opened"
  end
  if pr.state == "closed" and day_of(pr.closedAt) >= since then
    return "closed"
  end
  return "updated"
end

local DEED_WORDS =
  { merged = "Merged", opened = "Opened", closed = "Closed", updated = "Worked on" }

-- merged first, then opened, the rest after, so the draft leads with what shipped
local DEED_ORDER = { merged = 1, opened = 2, closed = 3, updated = 4 }

local function repo_name(pr)
  local repo = pr.repository or {}
  return repo.name or repo.nameWithOwner or "?"
end

--- The PR lines of the draft, what shipped first.
---@param prs table[]
---@param since string YYYY-MM-DD
---@param merged table<string, boolean>
---@return string[]
function M.pr_lines(prs, since, merged)
  local rows = {}
  for _, pr in ipairs(prs) do
    local deed = M.pr_deed(pr, since, merged)
    table.insert(rows, { deed = deed, pr = pr })
  end
  table.sort(rows, function(a, b)
    if DEED_ORDER[a.deed] ~= DEED_ORDER[b.deed] then
      return DEED_ORDER[a.deed] < DEED_ORDER[b.deed]
    end
    return (a.pr.number or 0) > (b.pr.number or 0)
  end)
  return vim.tbl_map(function(row)
    local draft = row.pr.isDraft and " (draft)" or ""
    return ("- %s %s#%d %s%s"):format(
      DEED_WORDS[row.deed],
      repo_name(row.pr),
      row.pr.number or 0,
      row.pr.title or "",
      draft
    )
  end, rows)
end

--- The commit lines of the draft, one block per repo, the busiest repo first.
---@param by_repo table<string, { subject: string }[]> repo name to its commits, newest first
---@return string[]
function M.commit_lines(by_repo)
  local names = vim.tbl_filter(function(name)
    return #by_repo[name] > 0
  end, vim.tbl_keys(by_repo))
  table.sort(names, function(a, b)
    if #by_repo[a] ~= #by_repo[b] then
      return #by_repo[a] > #by_repo[b]
    end
    return a < b
  end)
  local lines = {}
  for _, name in ipairs(names) do
    table.insert(lines, ("- %s (%d)"):format(name, #by_repo[name]))
    for _, commit in ipairs(by_repo[name]) do
      table.insert(lines, "  - " .. commit.subject)
    end
  end
  return lines
end

--- Every commit counted across repos.
---@param by_repo table<string, table[]>
---@return integer
function M.commit_count(by_repo)
  local count = 0
  for _, commits in pairs(by_repo) do
    count = count + #commits
  end
  return count
end

--- The whole draft, ready to paste: what was done since the last workday, today and blockers.
---@param report { since: string, by_repo: table<string, table[]>, prs: table[], merged: table<string, boolean>, unread?: boolean } unread when GitHub did not answer
---@return string[]
function M.draft(report)
  local lines = { "Since " .. report.since, "" }
  local prs = M.pr_lines(report.prs, report.since, report.merged)
  local commits = M.commit_lines(report.by_repo)
  if report.unread then
    vim.list_extend(lines, { "- GitHub did not answer, some PRs may be missing", "" })
  elseif #prs == 0 and #commits == 0 then
    vim.list_extend(lines, { "- Nothing committed or opened", "" })
  end
  if #prs > 0 then
    vim.list_extend(lines, { "Pull requests" })
    vim.list_extend(lines, prs)
    table.insert(lines, "")
  end
  if #commits > 0 then
    vim.list_extend(lines, { "Commits" })
    vim.list_extend(lines, commits)
    table.insert(lines, "")
  end
  vim.list_extend(lines, { "Today", "- ", "", "Blockers", "- None" })
  return lines
end

return M
