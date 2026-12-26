-- What a background job finishes opens by itself, and a window that takes the focus while you type
-- swallows the keys. So it waits until you are back in normal mode.
local M = {}

-- a terminal's normal mode counts too, an operator still waiting for its motion does not
local FREE = { n = true, nt = true }

local function free()
  return FREE[vim.api.nvim_get_mode().mode] == true
end

--- Opens something now in normal mode, or says it is ready and opens it once normal mode is back.
---@param what string its name, like "Commit draft"
---@param open fun()
function M.open(what, open)
  if free() then
    return open()
  end
  vim.notify(
    "Ready. It opens when you are back in normal mode.",
    vim.log.levels.INFO,
    { title = what, id = "yggdrasil_ready:" .. what }
  )
  local waiting
  waiting = vim.api.nvim_create_autocmd("ModeChanged", {
    -- the mode may only be passing by, so it is asked again once the keys settled
    callback = vim.schedule_wrap(function()
      if not waiting or not free() then
        return
      end
      vim.api.nvim_del_autocmd(waiting)
      waiting = nil
      open()
    end),
  })
end

return M
