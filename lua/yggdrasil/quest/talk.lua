-- The Claude of each quest in this nvim: its conversation, whether it waits for you, and the goodbye
-- that closes its tab before the next step.
local M = {}

-- the last words of a finished Claude stay this long before its tab closes
M.GOODBYE_MS = 3000

---@class QuestRun
---@field key string
---@field stage QuestStage|"answer"
---@field session string
---@field origin? string
---@field buf? integer
---@field idle? boolean its turn ended
---@field waiting? boolean it needs you and you are not looking
---@field leaving? boolean its goodbye is running
---@field step? string what comes after its goodbye
---@field offer? { step: string, left?: integer } the step told on screen, with its countdown
---@field farewell? boolean it already said its one goodbye
---@field go? fun() takes the step its tab proposes
---@field stop? fun() ends its countdown
---@field watching? boolean you were looking at it when it closed
---@field after? fun(watching: boolean)
---@field on_turn fun(run: QuestRun)
---@field on_end? fun()

---@type table<string, QuestRun>
local runs = {}

local function tab()
  return require("yggdrasil.claude_panel.tab")
end

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

--- The Claude working on a ticket here.
---@param key string
---@return QuestRun|nil
function M.get(key)
  return runs[key]
end

--- Every ticket with a Claude here.
---@return table<string, QuestRun>
function M.all()
  return runs
end

--- Whether Claude still keeps a conversation, so it can be picked up again.
---@param session string|nil
---@return boolean
function M.remembers(session)
  if not session then
    return false
  end
  local pattern = vim.fn.expand("~/.claude/projects") .. "/*/" .. session .. ".jsonl"
  return vim.fn.glob(pattern, false, true)[1] ~= nil
end

-- the bar over its tab tells it
local function offer(run, step, left)
  run.offer = step and { step = step, left = left } or nil
  require("yggdrasil.next").refresh()
end

local function forget_step(run)
  run.go = nil
  offer(run, nil)
end

-- what its own terminal says about it
local function follow(run)
  require("yggdrasil.quest.pulse").watch(run.buf, {
    busy = function()
      run.idle = false
      if run.waiting then
        run.waiting = nil
        changed()
      end
      if run.go and not run.farewell then
        return forget_step(run)
      end
      require("yggdrasil.next").refresh()
    end,
    quiet = function()
      run.idle = true
      require("yggdrasil.next").refresh()
      run.on_turn(run)
    end,
  })
  vim.keymap.set({ "n", "t" }, tab().NEXT, function()
    if run.go then
      return run.go()
    end
    -- without a step it is Claude's own key
    vim.fn.chansend(vim.bo[run.buf].channel, "\14")
  end, { buffer = run.buf, desc = "Take the next step of the quest" })
end

local function stop_counting(run)
  if run.stop then
    run.stop()
    run.stop = nil
  end
end

-- the tab tells it right before closing, so what follows waits for it to be gone
local function ended(run)
  require("yggdrasil.quest.pulse").stop(run.buf)
  stop_counting(run)
  if run.watching == nil then
    run.watching = vim.api.nvim_get_current_buf() == run.buf
  end
  vim.schedule(function()
    if runs[run.key] == run then
      runs[run.key] = nil
    end
    if run.on_end then
      run.on_end()
    end
    if run.after then
      return run.after(run.watching)
    end
    -- closed by hand, the step may be done all the same
    run.on_turn(run)
  end)
end

--- Opens Claude on a ticket, picking up the session given when Claude still has it. It is told
--- `resumed` then, or the prompt when there is none.
---@param opts { key: string, stage: QuestStage|"answer", title: string, prompt?: string, resumed?: string, dir: string, origin?: string, session?: string, quiet?: boolean, on_turn: fun(run: QuestRun), on_end?: fun() } on_end is told that its Claude is gone
---@return string|nil session nil when Claude could not start
function M.start(opts)
  local resume = M.remembers(opts.session)
  local session = resume and opts.session
    or require("yggdrasil.desk.actions").uuid(assert(vim.uv.random(16)))
  local run = {
    key = opts.key,
    stage = opts.stage,
    session = session,
    origin = opts.origin,
    on_turn = opts.on_turn,
    on_end = opts.on_end,
  }
  runs[opts.key] = run
  local opened = tab().open({
    id = opts.key,
    title = opts.key .. " · " .. opts.title,
    trail = opts.stage ~= "answer" and require("yggdrasil.quest.actions").trail(
      opts.stage --[[@as QuestStage]]
    ) or nil,
    prompt = resume and opts.resumed or opts.prompt,
    session = session,
    resume = resume,
    dir = opts.dir,
    quiet = opts.quiet,
    on_done = function()
      ended(run)
    end,
  })
  if not opened then
    runs[opts.key] = nil
    return nil
  end
  run.buf = tab().buffer(opts.key)
  follow(run)
  return session
end

local function stay(run)
  stop_counting(run)
  run.leaving = nil
  offer(run, run.step)
end

--- Ends a Claude and goes on once its tab is gone, told whether you were looking at it. It
--- counts down on screen, and a key typed meanwhile keeps the conversation open with the step on offer.
---@param run QuestRun
---@param delay integer
---@param after fun(watching: boolean)
---@param step? string what comes next, in a few words
function M.close(run, delay, after, step)
  run.leaving = true
  if runs[run.key] ~= run or not tab().alive(run.key) then
    return after(run.watching == true)
  end
  run.after, run.farewell, run.step = after, true, step or "back to the HUD"
  run.go = function()
    stop_counting(run)
    run.leaving = true
    run.watching = tab().visible(run.key)
    tab().finish(run.key)
  end
  run.stop = require("yggdrasil.quest.countdown").start(run.key, delay, {
    tick = function(left)
      offer(run, run.step, left)
    end,
    done = run.go,
    kept = function()
      if run.leaving and runs[run.key] == run then
        stay(run)
      end
    end,
    hears = function(key)
      return tab().visible(run.key) and key ~= vim.keycode(tab().NEXT)
    end,
  })
end

--- Says once that a Claude out of sight stands still until you answer.
---@param run QuestRun
---@param why? string
function M.call_for(run, why)
  if run.waiting or not tab().alive(run.key) or tab().visible(run.key) then
    return
  end
  run.waiting = true
  vim.notify(
    ("%s %s, Enter on the HUD opens it"):format(run.key, why or "needs your yes"),
    vim.log.levels.INFO,
    { title = "Quest" }
  )
  changed()
end

--- Offers the next step in a Claude's tab and leaves the moment to you.
---@param run QuestRun
---@param step string in a few words
---@param go fun()
---@param quietly? boolean when the row already tells it
function M.propose(run, step, go, quietly)
  run.go = go
  offer(run, step)
  if quietly then
    return
  end
  M.call_for(run, "is ready to " .. step)
end

-- what Claude reports in between, none of it says whether it waits for you
local ASIDE = { Status = true, SubagentStop = true, SessionEnd = true }

local function hear(run, hook)
  run.idle = hook == "Stop" or hook == "StopFailure"
  if hook == "Stop" then
    return run.on_turn(run)
  end
  if hook == "PermissionRequest" then
    return M.call_for(run)
  end
  if hook == "UserPromptSubmit" and run.leaving then
    stay(run)
  end
  if run.waiting then
    run.waiting = nil
    changed()
  end
end

--- Follows an event from Claude's hooks when it belongs to a quest.
---@param event { session?: string, hook: string }
function M.on_event(event)
  for _, run in pairs(runs) do
    if event.session == run.session and not ASIDE[event.hook] then
      return hear(run, event.hook)
    end
  end
end

return M
