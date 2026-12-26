-- One ranked queue out of everything that waits on you: tickets, questions, reviews, your own PRs and
-- quests. What is nobody's yet stays out of it. Fixed rules decide the order, so the same day always reads the same.
-- Pure logic only.
local tickets = require("yggdrasil.campaign.actions")
local course = require("yggdrasil.quest.actions")

local M = {}

M.BLOCKING, M.DUE, M.ACTIVE, M.DECIDE, M.NEXT = 1, 2, 3, 4, 5

-- a ticket or a PR nobody touched for this long is not today's work, whatever its status says
M.STALE_DAYS = 30
-- the last lane is the backlog, Jira's own list shows the rest of it
M.NEXT_LIMIT = 8
-- tickets that only differ in their [repo] share one row from this many on
M.COPIES = 3

local DAY = 86400
local PRIORITY_NAMES =
  { blocker = 0, critical = 0, highest = 0, high = 1, medium = 2, low = 3, lowest = 4 }
local NO_PRIORITY = 5

---@class QueueMove
---@field kind "waiting"|"checks"|"ci"|"changes"|"merge"|"review"|"reply"|"quest"|"work"|"analyze"|"approve"|"course"
---@field url? string
---@field key? string
---@field comment? string
---@field quest? table
---@field project? string
---@field status? string
---@field stage? string
---@field stopped? boolean its analysis has no Claude open

---@class QueueSignal
---@field lane integer
---@field weight integer order inside the lane, the lowest first
---@field why string
---@field mention? boolean
---@field move QueueMove
---@field at? integer epoch it waits since, the oldest first

---@class QueueRow
---@field id string the ticket, or the PR's address when no ticket is named
---@field label string
---@field summary string
---@field lane integer
---@field why string[] every reason it is here, the strongest first
---@field move QueueMove what the next step is
---@field preferred table<string, QueueMove>
---@field assigned? boolean from the signed in user’s Jira list
---@field group string
---@field reasons table<string, string> first reason in each HUD filter
---@field moves QueueMove[] every step its reasons offer, the next one first
---@field mention? table what somebody asked of you on it
---@field key? string ticket key
---@field copies? QueueRow[] the tickets a row of the same work stands for
---@field trail? string the whole course of its quest

--- Where a Jira priority stands, 0 for the most urgent. Reads "P1 - High" and "High" alike.
---@param name string|nil
---@return integer
function M.priority(name)
  local text = vim.trim(name or ""):lower()
  local level = text:match("^p(%d)")
  return level and tonumber(level) or PRIORITY_NAMES[text] or NO_PRIORITY
end

--- Seconds since the epoch of an ISO 8601 date, whatever offset it was written with.
---@param iso string|nil
---@return integer|nil
function M.epoch(iso)
  local y, m, d, h, min, s, rest = (iso or ""):match("^(%d+)-(%d+)-(%d+)T(%d+):(%d+):(%d+)(.*)$")
  if not y then
    return nil
  end
  y, m, d = tonumber(y), tonumber(m), tonumber(d)
  -- days from the civil calendar, counting years from March so the leap day falls at the end
  local year = m <= 2 and y - 1 or y
  local month = (m + 9) % 12
  local days = 365 * year
    + math.floor(year / 4)
    - math.floor(year / 100)
    + math.floor(year / 400)
    + math.floor((153 * month + 2) / 5)
    + d
    - 719469
  local sign, oh, om = rest:match("([+-])(%d%d):?(%d%d)$")
  local offset = sign and (tonumber(oh) * 3600 + tonumber(om) * 60) * (sign == "-" and -1 or 1) or 0
  return days * DAY + tonumber(h) * 3600 + tonumber(min) * 60 + tonumber(s) - offset
end

local function days_since(iso, now)
  local at = M.epoch(iso)
  return at and math.floor((now - at) / DAY) or 0
end

---@param book { rows: table<string, table> }
---@param id string
---@param about { key?: string, label?: string, summary?: string, priority?: string }
---@param signal QueueSignal
local function add(book, id, about, signal)
  local row = book.rows[id]
  if not row then
    row = { id = id, key = about.key, label = about.label or id, signals = {} }
    book.rows[id] = row
  end
  row.summary = row.summary or about.summary
  row.priority = math.min(row.priority or NO_PRIORITY, M.priority(about.priority))
  table.insert(row.signals, signal)
end

-- the PRs of a ticket share its row, one that names no ticket stands on its own
local function pull_identity(pr)
  local key = tickets.branch_ticket(pr.branch) or tickets.title_ticket(pr.title)
  local short = ("%s#%d"):format((pr.repo or ""):match("([^/]+)$") or "", pr.number or 0)
  return key or pr.url, { key = key, label = key or short, summary = pr.title }
end

local COURSE = {
  analyze = { weight = 0, why = "Quest, Claude is analyzing it" },
  implement = { weight = 0, why = "Quest, being built. Commit and open its PR to go on" },
  review = { weight = 3, why = "Quest, its PR waits for the merge" },
  qa = { weight = 0, why = "Quest, merged and on its way to QA" },
}

local function course_signal(quest)
  local step = COURSE[quest.stage]
  local signal = { lane = M.ACTIVE, weight = step.weight, why = step.why }
  if quest.waiting then
    signal.lane, signal.weight, signal.why = M.BLOCKING, 2, "Quest, Claude needs your yes"
  elseif quest.stopped then
    signal.why = "Quest, its analysis stopped halfway"
  elseif quest.elsewhere then
    signal.why = step.why .. ", in another window"
  end
  return signal
end

local function course_move(key, quest)
  return { kind = "course", key = key, stage = quest.stage, stopped = quest.stopped }
end

local function add_courses(book, courses)
  for key, quest in pairs(courses) do
    local signal = course_signal(quest)
    signal.move = course_move(key, quest)
    add(book, key, { key = key }, signal)
    book.rows[key].trail = course.trail(quest.stage)
  end
end

local function add_quests(book, quests, courses)
  -- a ticket on its course is told once, by the course
  quests = vim.tbl_filter(function(quest)
    return not courses[quest.ticket]
  end, quests)
  for _, quest in ipairs(quests) do
    local blocked = quest.stage == "blocked"
    add(book, quest.ticket, { key = quest.ticket }, {
      lane = blocked and M.NEXT or M.ACTIVE,
      weight = blocked and 3 or 0,
      why = ("Quest, %s"):format(quest.stage),
      move = { kind = "quest", quest = quest },
    })
  end
end

local function pull_signal(pr)
  local at = M.epoch(pr.updated)
  if pr.stale then
    return { lane = M.ACTIVE, weight = 3, why = "Refresh GitHub for #" .. pr.number, at = at },
      "checks"
  end
  if pr.ci == "failed" then
    return { lane = M.BLOCKING, weight = 1, why = ("CI failed on #%d"):format(pr.number), at = at },
      "ci"
  end
  if pr.review == "CHANGES_REQUESTED" then
    local why = ("Changes requested on #%d"):format(pr.number)
    return { lane = M.BLOCKING, weight = 2, why = why, at = at }, "changes"
  end
  if not pr.draft and pr.ci ~= "passed" then
    local why = pr.ci == "running" and "Checks running" or "Checks unconfirmed"
    return { lane = M.ACTIVE, weight = 3, why = why .. " on #" .. pr.number, at = at }, "checks"
  end
  if pr.review == "REVIEW_REQUIRED" and not pr.draft then
    return {
      lane = M.ACTIVE,
      weight = 4,
      why = "Checks passed, review required on #" .. pr.number,
      at = at,
    },
      "waiting"
  end
  if pr.review == "APPROVED" and not pr.draft then
    local why = ("#%d is approved with passing checks"):format(pr.number)
    return { lane = M.ACTIVE, weight = 1, why = why, at = at }, "merge"
  end
end

local function reconcile(pr, run)
  if not run or not pr.sha or run.sha ~= pr.sha or run.branch ~= pr.branch then
    return pr
  end
  if run.state == "failed" or (run.state == "running" and pr.ci == "passed") then
    return vim.tbl_extend("force", pr, { ci = run.state })
  end
  return pr
end

local function add_pulls(book, pulls, now, run)
  for _, pr in ipairs(pulls) do
    local signal, kind = pull_signal(reconcile(pr, run))
    if signal and days_since(pr.updated, now) <= M.STALE_DAYS then
      if pr.sha then
        signal.why = signal.why .. " · " .. pr.sha:sub(1, 8)
      end
      signal.move = { kind = kind, url = pr.url }
      local id, about = pull_identity(pr)
      add(book, id, about, signal)
      if kind == "ci" and pr.review == "CHANGES_REQUESTED" then
        add(book, id, about, {
          lane = M.BLOCKING,
          weight = 2,
          why = "Changes requested on #" .. pr.number,
          move = { kind = "changes", url = pr.url },
        })
      end
    end
  end
end

-- the open branch's own run, for a branch whose PR is not open yet
local function add_run(book, run, pulls)
  if not run or run.state ~= "failed" then
    return
  end
  local key = tickets.branch_ticket(run.branch)
  local id = key or run.branch
  for _, pr in ipairs(pulls) do
    if run.sha and pr.sha == run.sha and run.branch == pr.branch and not key then
      id = pr.url
    end
  end
  add(book, id, { key = key, summary = run.workflow }, {
    lane = M.BLOCKING,
    weight = 1,
    why = "CI failed on this branch",
    move = { kind = "ci", url = run.url },
  })
end

-- a robot can wait, a person asking cannot
local function review_lane(pr)
  if pr.draft then
    return M.NEXT
  end
  return pr.author:find("[bot]", 1, true) and M.DECIDE or M.BLOCKING
end

local function add_reviews(book, reviews)
  for _, pr in ipairs(reviews) do
    local id, about = pull_identity(pr)
    add(book, id, about, {
      lane = review_lane(pr),
      weight = 3,
      why = ("%s asked for your review on #%d"):format(pr.author, pr.number),
      move = { kind = "review", url = pr.url },
    })
  end
end

local function add_mentions(book, mentions)
  for _, mention in ipairs(mentions) do
    local move = { kind = "reply", key = mention.key, comment = mention.comment }
    if mention.review then
      move = { kind = "review", url = mention.review }
    end
    local about = { key = mention.key, summary = mention.summary, priority = mention.priority }
    local name = mention.author:match("^%S+") or mention.author
    add(book, mention.key, about, {
      mention = true,
      lane = mention.bot and M.DECIDE or M.BLOCKING,
      weight = 4,
      why = mention.bot and "Progress update requested"
        or ("%s asked: %s"):format(name, mention.ask),
      move = move,
      at = mention.at,
    })
    book.rows[mention.key].mention = mention
  end
end

local function step_of(issue, ready)
  if ready[issue.key] then
    return { kind = "approve", key = issue.key }
  end
  local unplanned = course.entry(issue.status, issue.category) == "choose"
  return {
    kind = unplanned and "analyze" or "work",
    key = issue.key,
    project = issue.project,
    status = issue.status,
  }
end

local function stuck(issue)
  local status = issue.status:lower()
  return status:find("block", 1, true) ~= nil or status == "on hold"
end

local function issue_place(issue, now)
  if stuck(issue) then
    return M.NEXT, 3, issue.status
  end
  if issue.category ~= "indeterminate" then
    return M.NEXT, 1, issue.status
  end
  local idle = days_since(issue.updated, now)
  if idle > M.STALE_DAYS then
    return M.NEXT, 2, ("%s, untouched for %d days"):format(issue.status, idle)
  end
  return M.ACTIVE, 2, issue.status
end

local function add_issues(book, sources, ready, now, today)
  for _, issue in ipairs(sources.issues or {}) do
    local quest = (sources.courses or {})[issue.key]
    local move = quest and course_move(issue.key, quest) or step_of(issue, ready)
    local lane, weight, why = issue_place(issue, now)
    add(book, issue.key, issue, { lane = lane, weight = weight, why = why, move = move })
    book.rows[issue.key].assigned = true
    if issue.due and issue.due <= today then
      add(book, issue.key, issue, {
        lane = M.DUE,
        weight = 1,
        why = issue.due == today and "Due today" or ("Overdue since %s"):format(issue.due),
        move = move,
        at = M.epoch(issue.due .. "T00:00:00Z"),
      })
    end
    if ready[issue.key] then
      add(book, issue.key, issue, {
        lane = M.DECIDE,
        weight = 1,
        why = "Analyzed, waits on your approval",
        move = move,
      })
    end
    if move.kind == "analyze" and vim.tbl_contains(sources.answered or {}, issue.key) then
      add(book, issue.key, issue, {
        lane = M.DECIDE,
        weight = 2,
        why = "You answered, now plan it",
        move = move,
      })
    end
  end
end

-- a ticket nobody took is not your work until its analysis waits on you
local function add_board(book, board, ready)
  for _, issue in ipairs(board) do
    if ready[issue.key] then
      add(book, issue.key, issue, {
        lane = M.DECIDE,
        weight = 1,
        why = "Analyzed, waits on your approval",
        move = step_of(issue, ready),
      })
    end
  end
end

local function stronger(a, b)
  for _, field in ipairs({ "lane", "weight" }) do
    if a[field] ~= b[field] then
      return a[field] < b[field]
    end
  end
  return (a.at or math.huge) < (b.at or math.huge)
end

local groups = {
  ci = "PR / CI",
  changes = "PR / CI",
  waiting = "PR / CI",
  checks = "PR / CI",
  merge = "PR / CI",
  review = "Reviews",
  reply = "Mentions",
  quest = "Work",
  course = "Work",
  work = "Work",
  analyze = "To do",
  read = "To do",
  approve = "Decisions",
}

-- the strongest reason places the row and says its next step
local function settle(row)
  table.sort(row.signals, stronger)
  local top = row.signals[1]
  row.group = top.mention and "Mentions" or groups[top.move.kind]
  row.lane, row.weight, row.at, row.move = top.lane, top.weight, top.at, top.move
  row.why, row.moves, row.reasons, row.preferred = {}, {}, {}, {}
  local offered = {}
  for _, signal in ipairs(row.signals) do
    local group = groups[signal.move.kind]
    row.preferred[group] = row.preferred[group] or signal.move
    row.reasons[group] = row.reasons[group] or signal.why
    if signal.mention then
      row.preferred.Mentions = row.preferred.Mentions or signal.move
      row.reasons.Mentions = row.reasons.Mentions or signal.why
    end
    local step = signal.move.kind .. (signal.move.url or "")
    if not offered[step] then
      offered[step] = true
      table.insert(row.moves, signal.move)
    end
    if not vim.tbl_contains(row.why, signal.why) then
      table.insert(row.why, signal.why)
    end
  end
  row.summary, row.signals = row.summary or "", nil
  return row
end

local function before(a, b)
  if a.lane ~= b.lane or a.weight ~= b.weight then
    return stronger(a, b)
  end
  if a.priority ~= b.priority then
    return a.priority < b.priority
  end
  if a.at ~= b.at then
    return (a.at or math.huge) < (b.at or math.huge)
  end
  return a.id < b.id
end

local function unowned_why(issue)
  local why = issue.holder and issue.holder .. " holds it in the backlog" or "Nobody has it yet"
  return stuck(issue) and issue.status .. ", " .. why or why
end

--- The team's tickets nobody works on, as rows of their own list, the blocked ones last.
---@param board table[]
---@param ready table<string, boolean>
---@return QueueRow[]
function M.unowned(board, ready)
  local book = { rows = {} }
  for _, issue in ipairs(board) do
    if not ready[issue.key] then
      add(book, issue.key, issue, {
        lane = M.NEXT,
        weight = stuck(issue) and 3 or 1,
        why = unowned_why(issue),
        move = step_of(issue, ready),
      })
    end
  end
  local rows = vim.tbl_map(settle, vim.tbl_values(book.rows))
  table.sort(rows, before)
  return rows
end

local function single_why(issue)
  if issue.mine then
    return "Yours, " .. issue.status
  end
  if issue.owner then
    return ("With %s, %s. Analyzing it for you or to delegate puts it under your name first"):format(
      issue.owner,
      issue.status
    )
  end
  return unowned_why(issue)
end

-- the ways on a ticket picked by hand: its own next step, then planning or reading it
local function single_moves(issue, move)
  local moves = { move }
  if issue.category == "done" then
    table.insert(moves, { kind = "read", key = issue.key })
  elseif move.kind == "work" then
    table.insert(moves, { kind = "analyze", key = issue.key, status = issue.status })
  end
  for _, one in ipairs(moves) do
    one.from, one.owner = issue.from, issue.owner
    if not one.from and issue.mine then
      one.from = { mine = true, status = issue.status }
    end
  end
  return moves
end

--- The row of one ticket picked by hand, whoever has it, with everything that can be done about it.
---@param issue table as the ticket finder gives it
---@param sources { mentions?: table[], courses?: table<string, table>, ready?: table<string, boolean> }
---@return QueueRow
function M.single(issue, sources)
  local book = { rows = {} }
  local why = single_why(issue)
  for order, move in ipairs(single_moves(issue, step_of(issue, sources.ready or {}))) do
    add(book, issue.key, issue, { lane = M.NEXT, weight = order, why = why, move = move })
  end
  add_mentions(
    book,
    vim.tbl_filter(function(mention)
      return mention.key == issue.key
    end, sources.mentions or {})
  )
  local quest = (sources.courses or {})[issue.key]
  if quest then
    add_courses(book, { [issue.key] = quest })
  end
  local row = settle(book.rows[issue.key])
  row.assigned = issue.mine
  return row
end

local function copy_title(row)
  if row.lane ~= M.NEXT then
    return nil
  end
  return row.summary:match("^%s*%b[]%s*(.-)%s*$")
end

-- the same work filed once per repo is one thing to decide, placed where its first ticket was
local function fold_copies(rows)
  local alike = {}
  for _, row in ipairs(rows) do
    local title = copy_title(row)
    if title then
      alike[title] = alike[title] or {}
      table.insert(alike[title], row)
    end
  end
  local folded, told = {}, {}
  for _, row in ipairs(rows) do
    local title = copy_title(row)
    local copies = title and alike[title] or {}
    if not title or #copies < M.COPIES then
      table.insert(folded, row)
    elseif not told[title] then
      told[title] = true
      table.insert(folded, {
        id = "copies:" .. title,
        label = ("%d alike"):format(#copies),
        summary = title,
        lane = M.NEXT,
        copies = copies,
      })
    end
  end
  return folded
end

--- The day's queue: one row per ticket, the most pressing first.
---@param sources { issues?: table[], mentions?: table[], answered?: string[], reviews?: table[], pulls?: table[], board?: table[], quests?: table[], courses?: table<string, table>, run?: table, ready?: table<string, boolean> }
---@param clock { now: integer, today: string }
---@return QueueRow[] rows
---@return integer hidden how many tickets of the backlog stayed out
function M.build(sources, clock)
  local book = { rows = {} }
  local ready = sources.ready or {}
  add_issues(book, sources, ready, clock.now, clock.today)
  add_board(book, sources.board or {}, ready)
  add_mentions(book, sources.mentions or {})
  add_reviews(book, sources.reviews or {})
  add_pulls(book, sources.pulls or {}, clock.now, sources.run)
  add_run(book, sources.run, sources.pulls or {})
  local courses = sources.courses or {}
  add_courses(book, courses)
  add_quests(book, sources.quests or {}, courses)
  local rows = vim.tbl_map(settle, vim.tbl_values(book.rows))
  table.sort(rows, before)
  local shown, backlog, hidden = {}, 0, 0
  for _, row in ipairs(fold_copies(rows)) do
    backlog = backlog + (row.lane == M.NEXT and 1 or 0)
    if backlog <= M.NEXT_LIMIT then
      table.insert(shown, row)
    else
      hidden = hidden + (row.copies and #row.copies or 1)
    end
  end
  return shown, hidden
end

return M
