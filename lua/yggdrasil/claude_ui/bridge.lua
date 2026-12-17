-- Tells the nvim Claude runs inside what Claude is doing. Claude started from nvim's terminal
-- inherits $NVIM, the editor's socket, so a hook connects to it, notifies and leaves without
-- waiting for an answer. Outside nvim, or when the editor is gone, it does nothing.
local bridge = require("yggdrasil.claude_ui.actions.bridge")

local M = {}

-- an editor running another config has no yggdrasil.summon, so the call checks before it runs
local RECEIVE =
  "local ok, summon = pcall(require, 'yggdrasil.summon') if ok then summon.receive(...) end"
-- the last bytes of a transcript hold the latest usage, the rest is history
local TAIL_BYTES = 65536

--- Sends one event to the editor, if Claude runs inside one.
---@param event table|nil from yggdrasil.claude_ui.actions.bridge
function M.send(event)
  local socket = vim.env.NVIM
  if not event or not socket or socket == "" then
    return
  end
  local ok, chan = pcall(vim.fn.sockconnect, "pipe", socket, { rpc = true })
  if not ok or not chan or chan == 0 then
    return
  end
  pcall(vim.rpcnotify, chan, "nvim_exec_lua", RECEIVE, { event })
  -- a fast request the editor answers even while it waits for a key, and only after reading the
  -- notification before it, so the hook never exits with the event still unsent
  pcall(vim.rpcrequest, chan, "nvim_get_mode")
  pcall(vim.fn.chanclose, chan)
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
