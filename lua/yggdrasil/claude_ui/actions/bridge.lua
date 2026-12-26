-- What a Claude Code hook tells the editor it runs in: each event trimmed to what yggdrasil/summon needs
-- (the tool, the file, where an edit landed, the tasks), never a file's contents. Pure logic only,
-- claude_ui/bridge.lua sends it over $NVIM.
local M = {}

-- the tools whose hooks reach the editor, the installer matches them so nothing else runs a hook
M.TOOLS =
  { "Edit", "MultiEdit", "Write", "NotebookEdit", "TodoWrite", "Bash", "Task", "Agent", "Skill" }
-- the names one tool goes by across versions of Claude Code, told to the editor as one
local ALIASES = { Agent = "Task" }
-- tools that change a file on disk
M.EDITS = { Edit = true, MultiEdit = true, Write = true, NotebookEdit = true }

-- enough of a replacement to find it in the buffer, without shipping a whole file over the socket
M.MAX_TEXT = 2000
-- what a task or a command is called on screen
M.MAX_LABEL = 120
-- enough of Claude's last answer to read what a skill came up with, from its heading to its end
M.MAX_REPLY = 20000
-- the context window a model has when nothing says otherwise
M.DEFAULT_WINDOW = 200000
M.LONG_WINDOW = 1000000

local function clip(text, size)
  if type(text) ~= "string" then
    return nil
  end
  return #text > size and text:sub(1, size) or text
end

-- Preserve the terminal result marker when a long report would push it past MAX_REPLY.
local function reply_text(text)
  if type(text) == "string" and #text > M.MAX_REPLY then
    local last = text:match("\n(YGG_RESULT[^\r\n]*)%s*$")
    if last then
      return last:sub(1, M.MAX_REPLY)
    end
  end
  return clip(text, M.MAX_REPLY)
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

-- what a Bash call did to git, read from Claude Code's gitOperation (seen in its transcripts,
-- not documented, so every field is checked): a commit, the branch pushed, a PR, its address and
-- what was done to it
local function git_of(response)
  local operation = type(response) == "table" and response.gitOperation or nil
  if type(operation) ~= "table" then
    return nil
  end
  local git = {}
  if type(operation.commit) == "table" then
    git.commit = true
  end
  if type(operation.push) == "table" and type(operation.push.branch) == "string" then
    git.push = clip(operation.push.branch, M.MAX_LABEL)
  end
  local pr = operation.pr
  if type(pr) == "table" and tonumber(pr.number) then
    git.pr = { number = tonumber(pr.number), action = tostring(pr.action or "") }
    if type(pr.url) == "string" and pr.url:match("^https://") then
      git.pr.url = pr.url
    end
  end
  return next(git) and git or nil
end

--- The exit code a failed Bash call reports, read from the error's first line.
---@param error string|nil like "Exit code 1\nError: ..."
---@return integer|nil
function M.exit_code(error)
  if type(error) ~= "string" then
    return nil
  end
  return tonumber(error:match("^Exit code (%d+)"))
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
    event.command = clip(input.command, M.MAX_LABEL)
    event.git = git_of(data.tool_response)
  elseif tool == "Task" then
    event.label = clip(input.description, M.MAX_LABEL)
    event.agent = input.subagent_type
  elseif tool == "Skill" then
    event.skill = input.skill
    event.args = clip(input.args, M.MAX_LABEL)
  end
end

--- The skill a prompt typed as a slash command runs, and its arguments.
---@param prompt string|nil like "/ticket-analyze SPLT-2621"
---@return string|nil skill
---@return string|nil args
function M.slash_skill(prompt)
  if type(prompt) ~= "string" then
    return nil, nil
  end
  local skill, args = prompt:match("^%s*/([%w:_%-]+)%s*(.-)%s*$")
  if not skill then
    return nil, nil
  end
  return skill, clip(args ~= "" and args or nil, M.MAX_LABEL)
end

-- the hooks the editor follows with nothing more than their name
local PLAIN = {
  StopFailure = true,
  SubagentStop = true,
  SessionEnd = true,
}

-- a tool that ran, nil for one the editor does not follow
local function tool_event(event, data)
  if not vim.tbl_contains(M.TOOLS, data.tool_name) then
    return nil
  end
  local tool = ALIASES[data.tool_name] or data.tool_name
  event.tool = tool
  tool_fields(event, tool, type(data.tool_input) == "table" and data.tool_input or {}, data)
  return event
end

-- only a command that ran and failed says something, an interrupted one was you stopping it
local function failure_event(event, data)
  if data.tool_name ~= "Bash" or data.is_interrupt then
    return nil
  end
  local input = type(data.tool_input) == "table" and data.tool_input or {}
  event.tool = "Bash"
  event.command = clip(input.command, M.MAX_LABEL)
  event.exit = M.exit_code(data.error)
  return event
end

--- Trims a hook's JSON to the event the editor reacts to.
---@param hook string the hook event, like "PostToolUse"
---@param data table the JSON Claude Code passed on stdin
---@return table|nil event nil for a hook the editor does not follow
function M.payload(hook, data)
  data = type(data) == "table" and data or {}
  local event =
    { hook = hook, session = data.session_id, mode = data.permission_mode, cwd = data.cwd }
  if hook == "PreToolUse" or hook == "PostToolUse" then
    return tool_event(event, data)
  end
  if hook == "PostToolUseFailure" then
    return failure_event(event, data)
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
  if hook == "UserPromptSubmit" then
    event.skill, event.args = M.slash_skill(data.prompt)
    return event
  end
  if hook == "Stop" then
    event.reply = reply_text(data.last_assistant_message)
    return event
  end
  return PLAIN[hook] and event or nil
end

-- the text of an assistant entry in a transcript, nil for any other entry
local function assistant_text(entry)
  local message = type(entry) == "table" and entry.type == "assistant" and entry.message or nil
  local content = type(message) == "table" and message.content or nil
  if type(content) ~= "table" then
    return nil
  end
  local parts = {}
  for _, block in ipairs(content) do
    if type(block) == "table" and block.type == "text" and type(block.text) == "string" then
      table.insert(parts, block.text)
    end
  end
  return #parts > 0 and table.concat(parts, "\n") or nil
end

--- What Claude answered last, read from the end of a transcript, for a Stop hook that does not
--- carry it.
---@param tail string the last bytes of the transcript, one JSON object per line
---@return string|nil
function M.reply_from_tail(tail)
  local lines = vim.split(tail or "", "\n", { plain = true })
  for index = #lines, 1, -1 do
    local line = lines[index]
    if line:find('"assistant"', 1, true) then
      local ok, entry = pcall(vim.json.decode, line)
      local text = ok and assistant_text(entry) or nil
      if text then
        return reply_text(text)
      end
    end
  end
  return nil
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
