-- Normalize observed lifecycle events separately from claims made by an agent.
local M = {}
local hooks = {
  SessionStart = "session opened",
  UserPromptSubmit = "turn submitted",
  PreToolUse = "tool started",
  PostToolUse = "tool returned",
  PostToolUseFailure = "tool failed",
  PermissionRequest = "confirmation requested",
  Stop = "turn ended",
  StopFailure = "turn failed",
  SessionEnd = "session closed",
}
local reported = {
  running = "running",
  waiting_confirmation = "confirmation requested",
  blocked = "blocked",
  completed = "completed",
  failed = "failed",
  cancelled = "cancelled",
}

local function identifier(value)
  return type(value) == "string" and #value > 0 and #value <= 80 and value:match("^[%w_-]+$")
end

--- Reduces a Claude hook to a bounded lifecycle observation, without transcript data.
---@param event table?
---@return table?
function M.claude(event)
  if type(event) ~= "table" or not identifier(event.session) or not hooks[event.hook] then
    return
  end
  return {
    key = "claude:" .. event.session,
    provider = "Claude",
    label = "Session " .. event.session:sub(1, 8),
    status = hooks[event.hook],
    source = "hook",
  }
end

--- Reduces a correlated result marker to a self reported status, never a review verdict.
---@param result table?
---@return table?
function M.result(result)
  if
    type(result) ~= "table"
    or not identifier(result.run)
    or not identifier(result.skill)
    or not reported[result.status]
    or (result.provider ~= "Codex" and result.provider ~= "Claude")
  then
    return
  end
  return {
    key = "run:" .. result.provider .. ":" .. result.run,
    provider = result.provider,
    label = result.skill .. " " .. result.run:sub(1, 8),
    status = reported[result.status],
    source = "reported",
  }
end

--- Records the most recent observation per key, with a bounded history.
---@param history table[]
---@param entry table
---@param limit integer
---@return table[]
function M.record(history, entry, limit)
  local next_history = { vim.deepcopy(entry) }
  for _, previous in ipairs(history) do
    if previous.key ~= entry.key and #next_history < limit then
      table.insert(next_history, previous)
    end
  end
  return next_history
end

return M
