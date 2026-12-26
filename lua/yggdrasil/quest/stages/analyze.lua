-- Analyze: Claude plans the ticket for you or for the team. Over once Jira has it In Progress under
-- your name, or under somebody else's.
local actions = require("yggdrasil.quest.actions")
local common = require("yggdrasil.quest.common")
local curtain = require("yggdrasil.quest.curtain")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local M = {}

local BUILD = "open its repository and build it"

local function outcome_of(ticket, me, analysis)
  local holders = require("yggdrasil.desk").holders()
  return actions.analyzed(ticket, me, holders, analysis.from, not analysis.mine)
end

local function say_away(key, ticket)
  common.tell(ticket.owner and (key .. " is with " .. ticket.owner) or (key .. " is closed"))
end

local function go_build(run, delay)
  local key = run.key
  run.leaving = true
  store.advance(key, "implement", { origin = run.origin }, function()
    talk.close(run, delay, function(watching)
      common.refresh()
      if watching then
        return require("yggdrasil.quest").build(key)
      end
      common.tell(key .. " is ready to build, Enter on the HUD starts it")
    end, BUILD)
  end)
end

local function settle(run, ticket, me, analysis)
  local key, outcome = run.key, outcome_of(ticket, me, analysis)
  if outcome == "away" then
    store.remove(key)
    return talk.close(run, talk.GOODBYE_MS, function(watching)
      say_away(key, ticket)
      common.refresh()
      if watching then
        curtain.go_home(run.origin)
      end
    end)
  end
  if outcome == "allowed" then
    return talk.propose(run, BUILD, function()
      go_build(run, 0)
    end)
  end
  if outcome ~= "mine" then
    return talk.call_for(run)
  end
  go_build(run, talk.GOODBYE_MS)
end

---@param key string
---@param analysis QuestAnalysis
---@param origin string|nil
local function open(key, analysis, origin)
  local title = analysis.mine and "Analyze for me" or "Analyze to delegate"
  curtain.enter(key, title, "analyze", function()
    local session = talk.start({
      key = key,
      stage = "analyze",
      title = title,
      prompt = actions.analyze_prompt(key, analysis.mine),
      resumed = actions.continue_prompt(),
      session = analysis.session,
      dir = analysis.dir,
      origin = origin,
      on_turn = function(run)
        common.ask_jira(run, function(_, ticket, me)
          settle(run, ticket, me, analysis)
        end)
      end,
    })
    if session then
      store.advance(key, "analyze", {
        analysis = vim.tbl_extend("force", analysis, { session = session }),
        origin = origin,
        pid = vim.uv.os_getpid(),
      })
    end
  end)
end

--- Starts an analysis from the beginning.
---@param key string
---@param mine boolean
---@param from? QuestFrom
function M.start(key, mine, from)
  open(key, { mine = mine, from = from, dir = common.repos_dir() }, common.here())
end

--- Goes on with an analysis that was cut. Jira may already have what it was for.
---@param key string
---@param record QuestRecord
function M.resume(key, record)
  if common.elsewhere(record) then
    return common.tell(key .. " is being analyzed in another editor window")
  end
  local analysis = assert(record.analysis)
  require("yggdrasil.quest.jira").read(key, function(ticket, me)
    local outcome = ticket and me and outcome_of(ticket, me, analysis)
    if ticket and outcome == "away" then
      store.remove(key)
      say_away(key, ticket)
      return common.refresh()
    end
    if outcome == "mine" then
      return store.advance(key, "implement", {}, function(saved)
        if saved then
          require("yggdrasil.quest").build(key)
        end
      end)
    end
    open(key, analysis, record.origin)
  end)
end

return M
