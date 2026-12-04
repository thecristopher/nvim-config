-- What a Claude Code hook tells the editor it runs in: each event trimmed to what yggdrasil/summon needs
-- (the tool, the file, where an edit landed, the tasks), never a file's contents. Pure logic only,
-- claude_ui/bridge.lua sends it over $NVIM.
local M = {}

-- the tools whose hooks reach the editor, the installer matches them so nothing else runs a hook
M.TOOLS = { "Edit", "MultiEdit", "Write", "NotebookEdit", "TodoWrite", "Bash", "Task" }
-- tools that change a file on disk
M.EDITS = { Edit = true, MultiEdit = true, Write = true, NotebookEdit = true }

-- enough of a replacement to find it in the buffer, without shipping a whole file over the socket
M.MAX_TEXT = 2000
-- what a task or a command is called on screen
M.MAX_LABEL = 120
-- the context window a model has when nothing says otherwise
M.DEFAULT_WINDOW = 200000
M.LONG_WINDOW = 1000000

local function clip(text, size)
  if type(text) ~= "string" then
    return nil
  end
  return #text > size and text:sub(1, size) or text
end

-- the line ranges an edit landed on, read from the patch Claude Code reports back
local function ranges(response)
  local patch = type(response) == "table" and response.structuredPatch or nil
  if type(patch) ~= "table" then
    return nil
  end
  local found = {}
  for _, hunk in ipairs(patch) do
    if type(hunk) == "table" and tonumber(hunk.newStart) then
      table.insert(found, { start = tonumber(hunk.newStart), count = tonumber(hunk.newLines) or 1 })
    end
  end
  return #found > 0 and found or nil
end

local function texts(input)
  if type(input.edits) == "table" then
    local found = {}
    for _, edit in ipairs(input.edits) do
      table.insert(found, clip(type(edit) == "table" and edit.new_string or nil, M.MAX_TEXT))
    end
    return found
  end
  local one = clip(input.new_string, M.MAX_TEXT)
  return one and { one } or nil
end

local function todos(input)
  if type(input.todos) ~= "table" then
    return nil
  end
  local found = {}
  for _, todo in ipairs(input.todos) do
    if type(todo) == "table" then
      table.insert(found, {
        content = clip(todo.content or todo.activeForm, M.MAX_LABEL) or "",
        status = todo.status or "pending",
      })
    end
  end
  return found
end

-- what each tool tells about itself, a tool not listed only says its name
local function tool_fields(event, tool, input, data)
  if M.EDITS[tool] then
    event.file = input.file_path or input.notebook_path
    event.texts = texts(input)
    event.ranges = ranges(data.tool_response)
  elseif tool == "TodoWrite" then
    event.todos = todos(input)
  elseif tool == "Bash" then
    event.label = clip(input.description or input.command, M.MAX_LABEL)
  elseif tool == "Task" then
    event.label = clip(input.description, M.MAX_LABEL)
    event.agent = input.subagent_type
  end
end

--- Trims a hook's JSON to the event the editor reacts to.
---@param hook string the hook event, like "PostToolUse"
---@param data table the JSON Claude Code passed on stdin
---@return table|nil event nil for a hook the editor does not follow
function M.payload(hook, data)
  data = type(data) == "table" and data or {}
  local event = { hook = hook, session = data.session_id, mode = data.permission_mode }
  if hook == "PreToolUse" or hook == "PostToolUse" then
    local tool = data.tool_name
    if not vim.tbl_contains(M.TOOLS, tool) then
      return nil
    end
    event.tool = tool
    tool_fields(event, tool, type(data.tool_input) == "table" and data.tool_input or {}, data)
    return event
  end
  if hook == "PermissionRequest" then
    event.tool = data.tool_name
    return event
  end
  if hook == "PreCompact" then
    event.trigger = data.trigger
    return event
  end
  if hook == "SessionStart" then
    event.source = data.source
    return event
  end
  local plain = {
    UserPromptSubmit = true,
    Stop = true,
    StopFailure = true,
    SubagentStop = true,
    SessionEnd = true,
  }
  return plain[hook] and event or nil
end

--- The window a model works in, larger for the long context models.
---@param model_id string|nil like "claude-sonnet-4[1m]"
---@return integer tokens
function M.window_for(model_id)
  if type(model_id) == "string" and model_id:find("[1m]", 1, true) then
    return M.LONG_WINDOW
  end
  return M.DEFAULT_WINDOW
end

-- the tokens a usage block says are in the window right now
local function tokens_in(usage)
  if type(usage) ~= "table" then
    return nil
  end
  local total = 0
  for _, key in ipairs({
    "input_tokens",
    "cache_read_input_tokens",
    "cache_creation_input_tokens",
  }) do
    total = total + (tonumber(usage[key]) or 0)
  end
  return total > 0 and total or nil
end

--- How much of the context window a statusline JSON says is used, 0 to 1, nil when it does not say.
---@param data table the statusline JSON
---@return number|nil
function M.context_used(data)
  local window = type(data) == "table" and data.context_window or nil
  if type(window) ~= "table" then
    return nil
  end
  local percent = tonumber(window.used_percentage)
  if percent then
    return math.max(0, math.min(1, percent / 100))
  end
  local size = tonumber(window.context_window_size)
  local used = tokens_in(window.current_usage)
  if size and size > 0 and used then
    return math.min(1, used / size)
  end
  return nil
end

--- How much of the window the last assistant message used, read from the end of a transcript.
---@param tail string the last bytes of the transcript, one JSON object per line
---@param window integer tokens the model holds
---@return number|nil used 0 to 1, nil when no line says
function M.usage_from_tail(tail, window)
  local lines = vim.split(tail or "", "\n", { plain = true })
  for index = #lines, 1, -1 do
    local line = lines[index]
    if line:find('"usage"', 1, true) then
      local ok, entry = pcall(vim.json.decode, line)
      local message = ok and type(entry) == "table" and entry.message or nil
      local used = tokens_in(type(message) == "table" and message.usage or nil)
      if used then
        return math.min(1, used / window)
      end
    end
  end
  return nil
end

--- What the statusline knows about the session, for the panel's crown.
---@param data table the statusline JSON
---@param context number|nil 0 to 1, from context_used or the transcript
---@return table event
function M.status(data, context)
  local model = type(data.model) == "table" and data.model or {}
  local cost = type(data.cost) == "table" and data.cost or {}
  return {
    hook = "Status",
    session = data.session_id,
    model = model.display_name,
    cost = tonumber(cost.total_cost_usd),
    lines_added = tonumber(cost.total_lines_added),
    lines_removed = tonumber(cost.total_lines_removed),
    context = context,
  }
end

return M
