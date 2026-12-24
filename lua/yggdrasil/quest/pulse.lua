-- Hears when a Claude stops working by watching its own terminal: a working Claude redraws every
-- second and one that is done stands still. It needs no hooks, which an organization can turn off.
local actions = require("yggdrasil.quest.actions")

local M = {}

M.CHECK_MS = 500

---@type table<integer, uv.uv_timer_t>
local timers = {}

--- Stops watching a terminal.
---@param buf integer|nil
function M.stop(buf)
  local timer = buf and timers[buf]
  if buf and timer then
    timers[buf] = nil
    timer:stop()
    timer:close()
  end
end

--- Watches a terminal until it is gone.
---@param buf integer
---@param on { busy: fun(), quiet: fun() } told once each time it starts moving or stands still
function M.watch(buf, on)
  M.stop(buf)
  local state = actions.pulse(nil, vim.api.nvim_buf_get_changedtick(buf), vim.uv.now())
  local timer = assert(vim.uv.new_timer())
  timers[buf] = timer
  timer:start(
    M.CHECK_MS,
    M.CHECK_MS,
    vim.schedule_wrap(function()
      if timers[buf] ~= timer then
        return
      end
      if not vim.api.nvim_buf_is_valid(buf) then
        return M.stop(buf)
      end
      local event
      state, event = actions.pulse(state, vim.api.nvim_buf_get_changedtick(buf), vim.uv.now())
      if event then
        on[event]()
      end
    end)
  )
  timer:unref()
end

return M
