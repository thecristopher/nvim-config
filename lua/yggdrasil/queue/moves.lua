-- The next step of each row in the queue. A step that could write in Jira asks first, or belongs to
-- a skill that asks before it posts.
local M = {}

local tab = require("yggdrasil.claude_panel.tab")

local function repos_dir()
  local cfg = require("yggdrasil.desk").config()
  local dir = cfg and vim.fn.expand(cfg.repos_dir) or ""
  return vim.fn.isdirectory(dir) == 1 and dir or vim.fn.getcwd()
end

local function claude(row, title, prompt)
  tab.open({
    id = row.id,
    title = row.label .. " · " .. title,
    prompt = prompt,
    dir = repos_dir(),
    on_done = function()
      require("yggdrasil.queue").refresh(true)
    end,
  })
end

local function opens(name)
  return function(move)
    return {
      {
        name = name,
        run = function()
          vim.ui.open(move.url)
        end,
      },
    }
  end
end

---@alias QueueStep { name: string, short?: string, run: fun() } short is its name in the footer

-- what each kind of move offers, the next step first
---@type table<string, fun(move: table, row: QueueRow): QueueStep[]>
local MOVES = {
  waiting = opens("Open the review thread"),
  checks = opens("Inspect the PR checks"),
  ci = opens("Open the failed run"),
  changes = opens("Open the PR's comments"),
  merge = opens("Open the PR to merge it"),
}

function MOVES.review(move, row)
  local function run()
    vim.notify("Reading the PR of " .. row.label, vim.log.levels.INFO, { title = "Queue" })
    require("yggdrasil.reviews.flow").open(
      move.url,
      false,
      { id = row.id, title = row.label .. " · Review" }
    )
  end
  return { { name = "Review the PR with Claude, published only after your yes", run = run } }
end

-- the skill drafts the answer and posts it only after a yes
function MOVES.reply(move)
  local function run()
    require("yggdrasil.quest.answer").start(move.key, move.comment, repos_dir())
  end
  return { { name = "Draft an answer with Claude, posted only after your yes", run = run } }
end

function MOVES.quest(move)
  local function run()
    local quest = move.quest
    local function resume(dir)
      local campaign = require("yggdrasil.campaign")
      campaign.refresh(dir, function(active)
        if active and active.id == quest.id then
          campaign.advance(dir, active)
        else
          vim.notify("Quest changed. Refresh the queue.", vim.log.levels.WARN)
        end
      end)
    end
    if quest.dir and not require("yggdrasil.repos").is_repo(quest.dir) then
      return vim.notify("Project unavailable", vim.log.levels.WARN)
    end
    if quest.dir and quest.dir ~= require("yggdrasil.git").repo() then
      return require("yggdrasil.repos").open(quest.dir, nil, quest.ticket, resume)
    end
    resume(require("yggdrasil.git").repo())
  end
  return { { name = "Continue the quest", run = run } }
end

function MOVES.approve()
  local function run()
    require("yggdrasil.desk").open()
  end
  return { { name = "Open the desk to approve its analysis", run = run } }
end

function MOVES.course(move)
  local names = {
    analyze = "Go back to its analysis",
    implement = "Open its repository and go on building",
    review = "Open its PR",
    qa = "Go on with the hand off to QA",
  }
  local quest = require("yggdrasil.quest")
  local steps = {
    {
      name = names[move.stage],
      run = function()
        quest.resume(move.key)
      end,
    },
  }
  if move.stopped then
    table.insert(steps, {
      name = "Drop its analysis, so the ticket asks again who takes it",
      short = "drop it",
      run = function()
        quest.drop(move.key)
      end,
    })
  end
  return steps
end

local function build(move)
  return {
    name = "Build it: open its repository, update it and start Claude",
    short = "build",
    run = function()
      require("yggdrasil.quest").build(move.key, move.status)
    end,
  }
end

local function read_step(move, row)
  return {
    name = "Only read it: analyze it without touching Jira",
    short = "only read",
    run = function()
      claude(
        row,
        "Analyze",
        ("/ticket-analyze %s, read only: do not write anything in Jira"):format(move.key)
      )
    end,
  }
end

function MOVES.read(move, row)
  return { read_step(move, row) }
end

function MOVES.analyze(move, row)
  local quest = require("yggdrasil.quest")
  local mine = {
    name = "It is for me: analyze it, then build it",
    short = "for me",
    run = function()
      quest.analyze(move.key, true, move.from)
    end,
  }
  local delegate = {
    name = "It is to delegate: analyze it and hand it to the team",
    short = "delegate",
    run = function()
      quest.analyze(move.key, false, move.from)
    end,
  }
  -- Enter never takes a ticket from whoever is on it
  if move.owner then
    return { read_step(move, row), mine, delegate }
  end
  local steps = { mine, delegate, read_step(move, row) }
  -- Refined is where an accepted plan leaves a ticket
  if row.assigned and (move.status or ""):lower() == "refined" then
    table.insert(steps, 3, build(move))
  end
  return steps
end

local function buildable(move)
  return move.kind == "work"
    and require("yggdrasil.quest.actions").entry(move.status or "", "indeterminate")
      == "implement"
end

function MOVES.work(move, row)
  local steps = {
    {
      name = "Go to its project",
      run = function()
        require("yggdrasil.jira").ticket(move.key)
      end,
    },
  }
  if row.assigned and buildable(move) then
    table.insert(steps, 1, build(move))
  end
  return steps
end

local function append(steps, move, row)
  vim.list_extend(steps, MOVES[move.kind](move, row))
end

--- Everything a row offers: the steps of each reason it is here, then where it lives.
---@param row QueueRow
---@param preferred? QueueMove
---@return QueueStep[]
function M.steps(row, preferred)
  local steps = {}
  if preferred then
    append(steps, preferred, row)
  end
  for _, move in ipairs(row.moves) do
    if move ~= preferred then
      append(steps, move, row)
    end
  end
  if row.mention then
    table.insert(steps, {
      name = "Nothing to answer, take it off the queue",
      run = function()
        require("yggdrasil.queue.feeds").dismiss(row.mention.comment)
      end,
    })
  end
  table.insert(steps, {
    name = row.key and "Open the ticket in the browser" or "Open the PR in the browser",
    run = function()
      M.browse(row)
    end,
  })
  return steps
end

--- Whether Claude is at work on a row.
---@param row QueueRow
---@return boolean
function M.working(row)
  return tab.alive(row.id)
end

--- Opens a row's brief, or goes to the Claude already working on it.
---@param row QueueRow
---@param preferred? QueueMove
function M.run(row, preferred)
  if tab.focus(row.id) then
    return
  end
  local move = preferred or row.move
  if move.kind == "quest" or move.kind == "course" then
    return MOVES[move.kind](move, row)[1].run()
  end
  require("yggdrasil.queue.brief").open(row, M.steps(row, preferred))
end

--- Opens a ticket's brief whatever its next step is, or goes to the Claude already working on it.
---@param row QueueRow
function M.choose(row)
  if not tab.focus(row.id) then
    require("yggdrasil.queue.brief").open(row, M.steps(row))
  end
end

--- Lists some tickets, each one opening its brief.
---@param rows QueueRow[]
---@param prompt string
function M.pick(rows, prompt)
  vim.ui.select(rows, {
    prompt = prompt,
    format_item = function(row)
      return ("%s  %s  ·  %s"):format(row.label, row.summary, row.why[1])
    end,
  }, function(row)
    if row then
      M.run(row)
    end
  end)
end

--- Opens where a row lives: its ticket, or its PR when it names none.
---@param row QueueRow
function M.browse(row)
  if row.key then
    return require("yggdrasil.jira").browse(row.key)
  end
  if row.move.url then
    vim.ui.open(row.move.url)
  end
end

return M
