-- Tells the nvim Claude runs inside what Claude is doing. Claude started from nvim's terminal
-- inherits $NVIM, the editor's socket, so a hook connects to it, notifies and leaves, giving up on
-- an editor too busy to read. Outside nvim, or when the editor is gone, it does nothing.
local bridge = require("yggdrasil.claude_ui.actions.bridge")

local M = {}

-- an editor running another config has no yggdrasil.summon, so the call checks before it runs
local RECEIVE =
  "local ok, summon = pcall(require, 'yggdrasil.summon') if ok then summon.receive(...) end"
-- the last bytes of a transcript hold the latest usage, the rest is history
local TAIL_BYTES = 65536

-- how long the editor has to answer. A busy one misses the event, Claude's tool call never waits
M.PATIENCE_MS = 300

-- the two messages of msgpack rpc sent: a notification, and a request to know it was read
local NOTIFY, REQUEST = 2, 0

-- a request nvim answers even while it waits for a key, and only after reading what came before it,
-- so the hook never leaves with the event still unread
local function messages(event)
  return vim.mpack.encode({ NOTIFY, "nvim_exec_lua", { RECEIVE, { event } } })
    .. vim.mpack.encode({ REQUEST, 1, "nvim_get_mode", {} })
end

local function deliver(socket, data)
  local pipe = assert(vim.uv.new_pipe(false))
  local over = false
  local function finish()
    over = true
  end
  pipe:connect(socket, function(err)
    if err then
      return finish()
    end
    pipe:read_start(finish)
    pipe:write(data)
  end)
  vim.wait(M.PATIENCE_MS, function()
    return over
  end, 5)
  if not pipe:is_closing() then
    pipe:close()
  end
end

--- Sends one event to the editor, if Claude runs inside one, saying which of its Claudes it is.
---@param event table|nil from yggdrasil.claude_ui.actions.bridge
function M.send(event)
  local socket = vim.env.NVIM
  if not event or not socket or socket == "" then
    return
  end
  event.place = vim.env.YGGDRASIL_CLAUDE_PLACE
  local encoded, data = pcall(messages, event)
  if encoded then
    pcall(deliver, socket, data)
  end
end

local function transcript_tail(path)
  local file = type(path) == "string" and io.open(path, "rb")
  if not file then
    return nil
  end
  local size = file:seek("end")
  file:seek("set", math.max(0, size - TAIL_BYTES))
  local tail = file:read("*a")
  file:close()
  return tail
end

--- Sends what a hook says, trimmed by bridge.payload. A Stop that does not carry Claude's last
--- answer reads it from the transcript, so a finished skill can be talked about.
---@param hook string
---@param data table the hook's JSON
function M.hook(hook, data)
  local event = bridge.payload(hook, data)
  if event and hook == "Stop" and not event.reply and vim.env.NVIM and vim.env.NVIM ~= "" then
    event.reply = bridge.reply_from_tail(transcript_tail(data.transcript_path) or "")
  end
  M.send(event)
end

--- Sends what the statusline knows: the model, the cost and how full the context is.
---@param data table the statusline JSON
function M.status(data)
  if not vim.env.NVIM or vim.env.NVIM == "" then
    return
  end
  local context = bridge.context_used(data)
  if not context then
    local model = type(data.model) == "table" and data.model.id or nil
    local tail = transcript_tail(data.transcript_path)
    context = tail and bridge.usage_from_tail(tail, bridge.window_for(model)) or nil
  end
  M.send(bridge.status(data, context))
end

return M
