-- :InsertTrace watches who ends insert mode: the keys right before it, typed or sent by a mapping or
-- plugin, written to yggdrasil_insert_trace.log in state. Off until you turn it on.
local actions = require("yggdrasil.trace.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_trace")
local log_file = vim.fn.stdpath("state") .. "/yggdrasil_insert_trace.log"
local memory = {}
local group

local function floats()
  local count = 0
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.api.nvim_win_get_config(win).relative ~= "" then
      count = count + 1
    end
  end
  return count
end

local function record()
  local event = vim.v.event --[[@as { old_mode: string, new_mode: string }]]
  if not actions.left_insert(event.old_mode, event.new_mode) then
    return
  end
  local line = actions.entry(tostring(os.date("%H:%M:%S")), vim.deepcopy(memory), {
    file = vim.fn.expand("%:~:."),
    filetype = vim.bo.filetype,
    floats = floats(),
    mode = event.new_mode,
  })
  require("yggdrasil.utils").write_state(log_file, { line }, "a")
end

local function start()
  vim.on_key(function(key, typed)
    actions.remember(
      memory,
      actions.describe_key(vim.fn.keytrans(key), vim.fn.keytrans(typed or ""))
    )
  end, ns)
  group = vim.api.nvim_create_augroup("yggdrasil_trace", { clear = true })
  vim.api.nvim_create_autocmd("ModeChanged", { group = group, callback = record })
end

local function stop()
  vim.on_key(nil, ns)
  if group then
    vim.api.nvim_del_augroup_by_id(group)
  end
  group, memory = nil, {}
end

--- Turns the insert trace on or off.
function M.toggle()
  if group then
    stop()
    return vim.notify(
      "Insert trace off, the log stays in " .. log_file,
      vim.log.levels.INFO,
      { title = "Insert trace" }
    )
  end
  start()
  vim.notify(
    "Insert trace on, writing to " .. log_file,
    vim.log.levels.INFO,
    { title = "Insert trace" }
  )
end

function M.setup()
  vim.api.nvim_create_user_command("InsertTrace", M.toggle, { desc = "Log who ends insert mode" })
end

return M
