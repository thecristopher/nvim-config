-- Implement: Claude builds the plan in the ticket's clone, in as many commits as it takes, and its
-- PR comes after them. Committing and publishing still wait for your Ctrl-S.
local actions = require("yggdrasil.quest.actions")
local clone = require("yggdrasil.quest.clone")
local common = require("yggdrasil.quest.common")
local curtain = require("yggdrasil.quest.curtain")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local M = {}

local STEPS = {
  commit = {
    label = "review and commit the changes",
    title = "Commit",
    open = function()
      require("yggdrasil.commit").open({ direct = true })
    end,
  },
  publish = {
    label = "open its PR",
    title = "Pull request",
    open = function()
      require("yggdrasil.pr").open({ direct = true })
    end,
  },
}

-- the countdown to each ticket's PR after a commit
---@type table<string, { left: integer, stop: fun() }>
local landing = {}

local function tab()
  return require("yggdrasil.claude_panel.tab")
end

-- the drafts work on the repository you are in, and going to another one is a travel of its own
local function open_in(key, dir, step)
  local repos = require("yggdrasil.repos")
  local title = key .. " · " .. step.title
  if repos.root(tab().origin_dir(key)) ~= dir then
    tab().leave(key)
    return repos.open(dir, nil, title, step.open)
  end
  curtain.draw(title, "implement", function()
    tab().leave(key)
  end, step.open)
end

local function offer(run, dir, name, quietly)
  local step = STEPS[name]
  talk.propose(run, step.label, function()
    open_in(run.key, dir, step)
  end, quietly)
end

--- Offers the next step of a build whose Claude stands still.
---@param run QuestRun
function M.settle(run)
  local dir = (store.get(run.key) or {}).dir
  if not dir then
    return talk.call_for(run)
  end
  clone.step(dir, run.key, function(name)
    if talk.get(run.key) ~= run or not run.idle then
      return
    end
    if not name then
      return talk.call_for(run)
    end
    offer(run, dir, name)
  end)
end

local function land(key)
  if landing[key] then
    landing[key].stop()
    landing[key] = nil
    require("yggdrasil.next").refresh()
  end
end

--- The seconds left before a PR opens by itself, the soonest one, nil while none counts down.
---@return integer|nil
function M.left()
  local soonest
  for _, count in pairs(landing) do
    soonest = math.min(soonest or count.left, count.left)
  end
  return soonest
end

--- Opens the draft of a ticket's PR, for a new one or the one it already has.
---@param key string
function M.publish(key)
  land(key)
  STEPS.publish.open()
end

local function count_down(dir, key)
  land(key)
  local count = { left = 0, stop = function() end }
  landing[key] = count
  count.stop = require("yggdrasil.quest.countdown").start("pr_" .. key, talk.GOODBYE_MS, {
    tick = function(left)
      count.left = left
      require("yggdrasil.next").refresh()
    end,
    done = function()
      land(key)
      if require("yggdrasil.repos").root() == dir then
        M.publish(key)
      end
    end,
    kept = function()
      land(key)
    end,
  })
end

--- Goes on after a commit: the rest of the changes first, then the PR unless you keep building.
---@param dir string
---@param key string
function M.committed(dir, key)
  local record = store.get(key)
  local building = record and record.stage == "implement"
  if not record or record.dir ~= dir or not (building or record.stage == "review") then
    return
  end
  clone.step(dir, key, function(name)
    local run = talk.get(key)
    if name and building and run and run.idle then
      -- its Claude still offers the commit that was just made
      offer(run, dir, name, true)
    end
    if name == "publish" and require("yggdrasil.repos").root() == dir then
      return count_down(dir, key)
    end
    if name == "commit" and building then
      common.tell(key .. " still has changes to commit, its PR comes after them")
    end
  end)
end

local function summary_of(key)
  for _, issue in ipairs(require("yggdrasil.jira").list() or {}) do
    if issue.key == key then
      return issue.summary
    end
  end
  return key
end

local function open(key, record, place)
  local session = talk.start({
    key = key,
    stage = "implement",
    title = "Implement",
    prompt = actions.implement_prompt(key, place),
    resumed = actions.continue_prompt(actions.where(place)),
    session = record.session,
    dir = record.dir,
    origin = record.origin,
    on_turn = M.settle,
    on_end = function()
      store.release(key, "implement")
    end,
  })
  if not session then
    return store.release(key, "implement")
  end
  store.advance(key, "implement", { session = session })
end

local function say_elsewhere(key)
  common.tell(key .. " is being worked on in another editor window")
end

-- the way into another repository already announced the step
local function arrive(key, dir, traveled)
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_quest:" .. key,
    title = "Quest",
    message = "Updating " .. vim.fs.basename(dir),
  })
  clone.prepare(dir, key, function(place, problem)
    if not place then
      store.release(key, "implement")
      return task:fail(problem or "Git did not answer")
    end
    task:done(("%s on %s"):format(vim.fs.basename(dir), place.branch))
    require("yggdrasil.campaign").track(dir, key, summary_of(key))
    local function start()
      open(key, store.get(key) or { dir = dir }, place)
    end
    if traveled then
      return start()
    end
    curtain.enter(key, "Implement", "implement", start)
  end)
end

--- Opens the ticket's repository, updates it when that is safe and has Claude build the plan, or go
--- on with the conversation it already has.
---@param key string
---@param record QuestRecord|nil
---@param status? string where its ticket stands, when the build starts now
function M.resume(key, record, status)
  record = record or {}
  if common.elsewhere(record) then
    return say_elsewhere(key)
  end
  local from = common.here()
  local origin = record.origin or from
  local function ready(dir)
    local fields = { dir = dir, origin = origin, began = status }
    store.take(key, "implement", fields, function(saved)
      if saved then
        return arrive(key, dir, dir ~= from)
      end
      if common.elsewhere(store.get(key) or {}) then
        return say_elsewhere(key)
      end
      common.warn(key .. " could not be saved, press Enter again")
    end)
  end
  local repos = require("yggdrasil.repos")
  if not record.dir or not repos.is_repo(record.dir) then
    return require("yggdrasil.jira").ticket(key, ready, true)
  end
  if record.dir == from then
    return ready(record.dir)
  end
  repos.open(record.dir, nil, key .. " · Implement", ready)
end

return M
