-- The Claude that drafts an answer on a ticket. Once Jira has your comment it says goodbye, so the
-- ticket goes on with its next step instead of leading back to a finished conversation.
local actions = require("yggdrasil.quest.actions")
local talk = require("yggdrasil.quest.talk")

local M = {}

local function refresh()
  require("yggdrasil.queue").refresh(true)
end

-- a ticket of yours nobody planned yet asks who takes it, any other waits on the HUD
local function go_on(key)
  if require("yggdrasil.quest.store").get(key) then
    return
  end
  for _, issue in ipairs(require("yggdrasil.jira").list() or {}) do
    if issue.key == key and actions.entry(issue.status, issue.category) == "choose" then
      return require("yggdrasil.queue").take(issue)
    end
  end
end

local function on_turn(run, comment)
  if talk.get(run.key) ~= run then
    -- closed by hand, the queue only has to look again
    return refresh()
  end
  -- one goodbye: whoever keeps talking after it wants this conversation open
  if run.farewell then
    return
  end
  require("yggdrasil.quest.jira").answered(run.key, comment, function(answered, problem)
    if problem then
      return vim.notify(
        ("Could not check your answer on %s: %s"):format(run.key, problem),
        vim.log.levels.WARN,
        { title = "Quest" }
      )
    end
    if run.farewell or talk.get(run.key) ~= run then
      return
    end
    if not answered then
      return talk.call_for(run)
    end
    talk.close(run, talk.GOODBYE_MS, function(watching)
      refresh()
      if watching then
        go_on(run.key)
      end
    end, "choose what to do with the ticket")
  end)
end

--- Has Claude draft an answer to a comment, posted only after your yes.
---@param key string
---@param comment string the comment's id
---@param dir string
function M.start(key, comment, dir)
  talk.start({
    key = key,
    stage = "answer",
    title = "Answer",
    prompt = ("/ticket-reply %s comment %s"):format(key, comment),
    dir = dir,
    on_turn = function(run)
      on_turn(run, comment)
    end,
  })
end

return M
