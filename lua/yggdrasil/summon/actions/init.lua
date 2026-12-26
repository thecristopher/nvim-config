-- What Claude is doing, folded from the events its hooks send (yggdrasil/claude_ui/bridge): the phase
-- the panel shows, the helpers alive, the tasks and what the turn has touched so far. Pure logic
-- only, yggdrasil/summon feeds it and hands the state to the crown, the aura, the trail and the quest.
local skills = require("yggdrasil.summon.actions.skills")

local M = {}

-- what Claude can be doing, in the order the crown words them
M.PHASES = { "idle", "thinking", "editing", "running", "waiting", "compacting" }

-- tools that change files and tools that run commands, the rest only think
local EDITING = { Edit = true, MultiEdit = true, Write = true, NotebookEdit = true }

-- Claude Code's permission modes, by the sigil the lore draws for each
local MODES = {
  default = "default",
  plan = "plan",
  acceptEdits = "accept",
  bypassPermissions = "bypass",
}

--- A session nobody has heard from yet.
---@return table
function M.initial()
  return {
    phase = "idle",
    mode = "default",
    crew = 0,
    compactions = 0,
    todos = nil,
    turn = nil,
    last_turn = nil,
    skill = nil,
    skill_done = nil,
    status = {},
  }
end

--- The sigil key for a permission mode, default for one it does not know.
---@param mode string|nil like "acceptEdits"
---@return string
function M.mode_key(mode)
  return MODES[mode] or "default"
end

local function new_turn(now)
  return { started = now, files = {}, order = {}, edits = 0, tools = {}, crew_peak = 0 }
end

-- a tool can arrive before the prompt that started it was heard, the turn starts there instead
local function turn_of(state, now)
  state.turn = state.turn or new_turn(now)
  return state.turn
end

local function count_tool(turn, tool)
  turn.tools[tool] = (turn.tools[tool] or 0) + 1
end

local function touch(turn, file)
  if not file or turn.files[file] then
    return
  end
  turn.files[file] = true
  table.insert(turn.order, file)
end

--- How a turn went, for the card that closes it.
---@param turn table|nil
---@param now integer milliseconds
---@param failed boolean
---@return table|nil summary nil when no turn was running
function M.summary(turn, now, failed)
  if not turn then
    return nil
  end
  local tools = {}
  for name, count in pairs(turn.tools) do
    table.insert(tools, { name = name, count = count })
  end
  table.sort(tools, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end
    return a.name < b.name
  end)
  return {
    duration_ms = math.max(0, now - turn.started),
    files = vim.deepcopy(turn.order),
    edits = turn.edits,
    tools = tools,
    crew = turn.crew_peak,
    failed = failed,
  }
end

-- the skill the session runs from now on, the one she talks about once its work is done
local function start_skill(state, event)
  local name = skills.name(event.skill)
  if name then
    state.skill = { name = name, args = event.args }
  end
end

local function on_tool_before(state, event, now)
  if event.tool == "Skill" then
    start_skill(state, event)
  end
  local turn = turn_of(state, now)
  count_tool(turn, event.tool)
  if EDITING[event.tool] then
    state.phase = "editing"
  elseif event.tool == "Bash" then
    state.phase = "running"
  elseif event.tool == "Task" then
    state.crew = state.crew + 1
    turn.crew_peak = math.max(turn.crew_peak, state.crew)
    state.phase = "thinking"
  end
end

local function on_tool_after(state, event, now)
  local turn = turn_of(state, now)
  if EDITING[event.tool] then
    touch(turn, event.file)
    turn.edits = turn.edits + 1
  end
  if event.tool == "TodoWrite" and event.todos then
    state.todos = event.todos
  end
  state.phase = "thinking"
end

local function on_stop(state, now, failed, reply)
  local turn = state.turn
  state.skill_done = skills.outcome(state.skill, turn and {
    files = turn.order,
    edits = turn.edits,
    failed = failed,
  }, reply)
  if state.skill_done then
    state.skill.done = true
  end
  state.last_turn = M.summary(state.turn, now, failed)
  state.turn = nil
  state.crew = 0
  state.phase = "idle"
end

local function on_session(state, event)
  -- a compaction ends in a new SessionStart that keeps the turn going
  if event.source == "compact" then
    state.phase = state.turn and "thinking" or "idle"
    return
  end
  state.phase, state.crew, state.todos, state.turn = "idle", 0, nil, nil
  state.skill = nil
  if event.source ~= "resume" then
    state.compactions = 0
  end
end

local HANDLERS = {
  UserPromptSubmit = function(state, event, now)
    start_skill(state, event)
    state.turn = new_turn(now)
    state.crew = 0
    state.phase = "thinking"
  end,
  PreToolUse = on_tool_before,
  PostToolUse = on_tool_after,
  PermissionRequest = function(state, event)
    state.phase = "waiting"
    state.waiting_for = event.tool
  end,
  PreCompact = function(state)
    state.phase = "compacting"
    state.compactions = state.compactions + 1
  end,
  SubagentStop = function(state)
    state.crew = math.max(0, state.crew - 1)
  end,
  Stop = function(state, event, now)
    on_stop(state, now, false, event.reply)
  end,
  StopFailure = function(state, _, now)
    on_stop(state, now, true)
  end,
  SessionStart = on_session,
  SessionEnd = function(state)
    state.phase, state.crew, state.todos, state.turn = "idle", 0, nil, nil
    state.skill = nil
  end,
  -- its terminal stands still with no hook saying so, as after Esc. The turn is kept, a hook that
  -- comes later still finds it
  Quiet = function(state)
    if state.phase ~= "waiting" then
      state.phase, state.crew = "idle", 0
    end
  end,
  Status = function(state, event)
    for _, key in ipairs({ "model", "cost", "lines_added", "lines_removed", "context" }) do
      if event[key] ~= nil then
        state.status[key] = event[key]
      end
    end
  end,
}

--- Folds one event into the state, returning a new state and leaving the old one untouched.
---@param state table from initial or an earlier reduce
---@param event table from yggdrasil.claude_ui.actions.bridge
---@param now integer milliseconds on the editor's clock
---@return table
function M.reduce(state, event, now)
  local handler = HANDLERS[event.hook]
  if not handler then
    return state
  end
  local next_state = vim.deepcopy(state)
  if event.mode then
    next_state.mode = M.mode_key(event.mode)
  end
  if event.hook ~= "PermissionRequest" then
    next_state.waiting_for = nil
  end
  next_state.skill_done = nil
  handler(next_state, event, now)
  return next_state
end

--- Whether a turn ran long enough to be worth its own card, like the sound that calls you back.
---@param summary table|nil
---@param long_ms integer
---@return boolean
function M.worth_a_card(summary, long_ms)
  return summary ~= nil and (summary.failed or summary.duration_ms >= long_ms)
end

return M
