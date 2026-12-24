-- QA: Claude prepares the test cases out of sight and hands the ticket over after one yes. Over once
-- Jira has it in Ready for QA/QC under somebody else's name.
local actions = require("yggdrasil.quest.actions")
local common = require("yggdrasil.quest.common")
local curtain = require("yggdrasil.quest.curtain")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local M = {}

local NOTIFY =
  "If I already said yes and scripts/notify_qa.sh is not running, run it again unless the ticket was handed over."

local function settle(run, ticket, me)
  if not actions.handed(ticket, me) then
    return talk.call_for(run)
  end
  store.remove(run.key)
  talk.close(run, talk.GOODBYE_MS, function(watching)
    common.refresh()
    require("yggdrasil.banner").show("great", {
      subtitle = ("%s · %s"):format(run.key, ticket.owner or "QA"),
      merchant = false,
    })
    if watching then
      curtain.go_home(run.origin)
    end
  end)
end

--- Starts the hand off, or goes on with it when Claude already had it.
---@param key string
---@param record QuestRecord
---@param quiet boolean out of sight until it needs you
function M.open(key, record, quiet)
  local here = record.dir and vim.fn.isdirectory(record.dir) == 1
  local session = talk.start({
    key = key,
    stage = "qa",
    title = "Hand off to QA",
    prompt = actions.qa_prompt(key, record),
    resumed = record.asked and actions.continue_prompt(NOTIFY) or nil,
    dir = here and record.dir or common.repos_dir(),
    origin = record.origin,
    session = record.session,
    quiet = quiet,
    on_turn = function(run)
      common.ask_jira(run, settle)
    end,
  })
  if session then
    store.advance(key, "qa", { session = session, asked = true })
  end
end

--- Goes on with a hand off that was cut.
---@param key string
---@param record QuestRecord
function M.resume(key, record)
  if common.elsewhere(record) then
    return common.tell(key .. " is being handed to QA in another editor window")
  end
  store.advance(key, "qa", { pid = vim.uv.os_getpid() }, function(saved)
    if saved then
      curtain.enter(key, "Hand off to QA", "qa", function()
        M.open(key, saved, false)
      end)
    end
  end)
end

return M
