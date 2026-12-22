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
    if quest.dir and quest.dir ~= require("yggdrasil.git").repo() then
      return require("yggdrasil.campaign.overview").travel(quest.dir, quest)
    end
    require("yggdrasil.campaign").next()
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

--- Everything a row offers: the steps of each reason it is here, then where it lives.
---@param row QueueRow
---@return QueueStep[]
function M.steps(row)
  local steps = {}
  for _, move in ipairs(row.moves) do
    vim.list_extend(steps, MOVES[move.kind](move, row))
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
function M.run(row)
  if not tab.focus(row.id) then
    require("yggdrasil.queue.brief").open(row, M.steps(row))
  end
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
