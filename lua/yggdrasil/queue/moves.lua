-- The next step of each row in the queue. A step that could write in Jira asks first, or belongs to
-- a skill that asks before it posts.
local M = {}

local tab = require("yggdrasil.claude_panel.tab")

local function claude(row, title, prompt)
  local cfg = require("yggdrasil.desk").config()
  local dir = cfg and vim.fn.expand(cfg.repos_dir) or vim.fn.getcwd()
  tab.open({
    id = row.id,
    title = row.label .. " · " .. title,
    prompt = prompt,
    dir = vim.fn.isdirectory(dir) == 1 and dir or vim.fn.getcwd(),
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

---@alias QueueStep { name: string, run: fun() }

-- what each kind of move offers, the next step first
---@type table<string, fun(move: table, row: QueueRow): QueueStep[]>
local MOVES = {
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
function MOVES.reply(move, row)
  local function run()
    claude(row, "Answer", ("/ticket-reply %s comment %s"):format(move.key, move.comment))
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

function MOVES.analyze(move, row)
  local ask = "/ticket-analyze " .. move.key
  return {
    {
      name = "Analyze it with Claude, reading only",
      run = function()
        claude(row, "Analyze", ask .. ", read only: do not write anything in Jira")
      end,
    },
    {
      name = "Analyze it and take it, assigned to you and moved to Planning",
      run = function()
        claude(row, "Analyze", ask)
      end,
    },
  }
end

function MOVES.work(move)
  return {
    {
      name = "Go to its project",
      run = function()
        require("yggdrasil.jira").project(move.project)
      end,
    },
    {
      name = "Implement it with Claude",
      run = function()
        require("yggdrasil.desk").implement(move.key)
      end,
    },
  }
end

local function guided(move)
  return {
    name = "Open project and resume " .. move.key .. " from its saved step",
    run = function()
      require("yggdrasil.jira").project(move.project, function(dir)
        require("yggdrasil.campaign").guide(dir, move.key)
      end)
    end,
  }
end

local function append(steps, move, row)
  if move.project and row.assigned and (move.kind == "analyze" or move.kind == "work") then
    table.insert(steps, guided(move))
  end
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
  if row.assigned and move.project and (move.kind == "analyze" or move.kind == "work") then
    return guided(move).run()
  end
  if move.kind == "quest" then
    return MOVES.quest(move, row)[1].run()
  end
  require("yggdrasil.queue.brief").open(row, M.steps(row, preferred))
end

--- Lists the team's tickets nobody took, each one opening its brief.
---@param rows QueueRow[]
function M.pick(rows)
  vim.ui.select(rows, {
    prompt = "Tickets nobody has yet",
    format_item = function(row)
      return row.label .. "  " .. row.summary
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
