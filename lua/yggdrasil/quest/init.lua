-- One course for every ticket, from the HUD to QA. Each step lives in its own file of `stages`, and
-- all a quest needs to go on after a crash is its record in `store`. A step ends only when Jira or
-- GitHub says so, never because Claude said it was done.
local actions = require("yggdrasil.quest.actions")
local common = require("yggdrasil.quest.common")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local M = {}

local POLL_MS = 5 * 60 * 1000
-- a list from Jira counts against a quest only when it was asked for after the quest moved
local LIST_MARGIN = 60
-- a ticket that left your list is asked about this often at most
local PROGRESS_SECONDS = 5 * 60

local asked = {}
local timer

---@param name QuestStage
local function stage(name)
  return require("yggdrasil.quest.stages." .. name)
end

local function focus(key)
  return require("yggdrasil.claude_panel.tab").focus(key)
end

--- Whether quests move on their own when a PR opens or merges.
---@return boolean
function M.enabled()
  return vim.g.yggdrasil_quest ~= false
end

--- Has Claude analyze a ticket, to build it yourself or to hand it to somebody on the team.
---@param key string
---@param mine boolean
---@param from? QuestFrom
function M.analyze(key, mine, from)
  if not focus(key) then
    stage("analyze").start(key, mine, from)
  end
end

--- Opens a ticket's repository and has Claude build the plan, or go on with it.
---@param key string
---@param status? string where its ticket stands, when it is built without an analysis
function M.build(key, status)
  if not focus(key) then
    stage("implement").resume(key, store.get(key), status)
  end
end

--- Goes on with an open quest from its current step.
---@param key string
function M.resume(key)
  if focus(key) then
    return
  end
  local record = store.get(key)
  if not record then
    return common.warn(key .. " has no open quest")
  end
  stage(record.stage).resume(key, record)
end

--- Lets go of a quest without touching its ticket.
---@param key string
function M.drop(key)
  store.remove(key)
end

--- Asks GitHub about the PRs under review.
function M.watch()
  if M.enabled() then
    -- another nvim may have moved them
    require("yggdrasil.memory").refresh(stage("review").watch)
  end
end

-- local progress can outlive a ticket that moved on outside the editor, so Jira is asked about one
-- that left your list
local function settle_progress(issues)
  local dir = common.here()
  local key = require("yggdrasil.campaign").building(dir)
  if not key or os.time() - (asked[key] or 0) < PROGRESS_SECONDS then
    return
  end
  for _, issue in ipairs(issues) do
    if issue.key == key then
      return
    end
  end
  asked[key] = os.time()
  require("yggdrasil.quest.jira").read(key, function(ticket, me)
    if ticket and me and actions.over(ticket, me) then
      require("yggdrasil.campaign").settle(dir, key)
    end
  end)
end

-- a ticket reassigned or closed by hand in Jira ends its quest here too
local function sweep()
  local jira = require("yggdrasil.jira")
  local issues, fetched = jira.list(), jira.fetched()
  if not issues or not fetched then
    return
  end
  local function over(key, record)
    return fetched - record.at > LIST_MARGIN
      and not talk.get(key)
      and not common.elsewhere(record)
      and actions.gone(key, record, issues)
  end
  for key, record in pairs(store.all()) do
    if over(key, record) then
      store.update(key, function(newest)
        if newest and not over(key, newest) then
          return false
        end
      end)
    elseif fetched - record.at > LIST_MARGIN and actions.moved_on(key, record, issues) then
      store.update(key, function(newest)
        if not newest or not newest.began then
          return false
        end
        newest.began = nil
        return newest
      end)
    end
  end
  settle_progress(issues)
end

--- The open quests as the queue tells them.
---@return table<string, { stage: QuestStage, waiting: boolean, elsewhere: boolean, stopped: boolean }>
function M.quests()
  local open = {}
  for key, record in pairs(store.all()) do
    local elsewhere = common.elsewhere(record)
    local stopped = record.stage == "analyze" and not elsewhere
    open[key] = { stage = record.stage, waiting = false, elsewhere = elsewhere, stopped = stopped }
  end
  for key, run in pairs(talk.all()) do
    -- an answer is no step of the course
    if run.stage ~= "answer" then
      local waiting = run.waiting == true
      open[key] = { stage = run.stage, waiting = waiting, elsewhere = false, stopped = false }
    end
  end
  return open
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_quest", { clear = true })
  local function on(event, pattern, callback)
    vim.api.nvim_create_autocmd(event, { group = group, pattern = pattern, callback = callback })
  end
  on("User", "YggdrasilClaude", function(args)
    if args.data and args.data.event then
      talk.on_event(args.data.event)
    end
  end)
  on("User", "YggdrasilPublished", function(args)
    local data = args.data or {}
    local key = actions.key_of(data.branch)
    if M.enabled() and key and data.url then
      stage("review").enter(key, data.url, data.root)
    end
  end)
  on("User", "YggdrasilCommitSettled", function(args)
    local data = args.data or {}
    local key = actions.key_of(data.branch)
    if M.enabled() and key then
      stage("implement").committed(data.root, key)
    end
  end)
  on("User", "YggdrasilJiraChanged", sweep)
  on({ "VimEnter", "FocusGained" }, "*", function()
    if #vim.api.nvim_list_uis() > 0 then
      vim.schedule(M.watch)
    end
  end)
  if not timer then
    timer = assert(vim.uv.new_timer())
    timer:start(POLL_MS, POLL_MS, vim.schedule_wrap(M.watch))
    timer:unref()
  end
end

return M
