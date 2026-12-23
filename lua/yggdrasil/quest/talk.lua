-- The Claude of each quest in this nvim: its conversation, whether it waits for you, and the goodbye
-- that closes its tab before the next step.
local M = {}

-- the last words of a finished Claude stay this long before its tab closes
M.GOODBYE_MS = 3000

---@class QuestRun
---@field key string
---@field stage QuestStage
---@field session string
---@field origin? string
---@field buf? integer
---@field idle? boolean its turn ended
---@field waiting? boolean it needs you and you are not looking
---@field leaving? boolean its goodbye is running
---@field watching? boolean you were looking at it when it closed
---@field after? fun(watching: boolean)
---@field on_turn fun(run: QuestRun)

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

-- the tab tells it right before closing, so what follows waits for it to be gone
local function ended(run)
  if run.watching == nil then
    run.watching = vim.api.nvim_get_current_buf() == run.buf
  end
  vim.schedule(function()
    if runs[run.key] == run then
      runs[run.key] = nil
    end
    if run.after then
      return run.after(run.watching)
    end
    -- closed by hand, the step may be done all the same
    run.on_turn(run)
  end)
end

--- Opens Claude on a ticket, picking up the session given when Claude still has it.
---@param opts { key: string, stage: QuestStage, title: string, prompt?: string, dir: string, origin?: string, session?: string, quiet?: boolean, on_turn: fun(run: QuestRun) }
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
  }
  runs[opts.key] = run
  local opened = tab().open({
    id = opts.key,
    title = opts.key .. " · " .. opts.title,
    prompt = opts.prompt,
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
  return session
end

--- Ends a Claude and goes on once its tab is gone, told whether you were looking at it. A prompt
--- sent during the goodbye keeps the conversation open.
---@param run QuestRun
---@param delay integer
---@param after fun(watching: boolean)
function M.close(run, delay, after)
  run.leaving = true
  if runs[run.key] ~= run or not tab().alive(run.key) then
    return after(run.watching == true)
  end
  run.after = after
  vim.defer_fn(function()
    if run.leaving and runs[run.key] == run then
      run.watching = tab().visible(run.key)
      tab().finish(run.key)
    end
  end, delay)
end

--- Says once that a Claude out of sight stands still until you answer.
---@param run QuestRun
function M.call_for(run)
  if run.waiting or not tab().alive(run.key) or tab().visible(run.key) then
    return
  end
  run.waiting = true
  vim.notify(
    run.key .. " needs your yes, Enter on the HUD opens it",
    vim.log.levels.INFO,
    { title = "Quest" }
  )
  changed()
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
  if hook == "UserPromptSubmit" then
    run.leaving = nil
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
