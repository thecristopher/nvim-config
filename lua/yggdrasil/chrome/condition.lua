-- The character's condition instrument, reacting to diagnostics, edits and saves.
local M = {}
local actions = require("yggdrasil.chrome.actions.surface")
local saved, progress, running

--- Returns the character's condition instrument for the active source buffer.
---@return string
function M.statusline()
  local surface = require("yggdrasil.skin").presentation().surface
  if not surface or vim.bo.buftype ~= "" then
    return ""
  end
  local counts = vim.diagnostic.count(0)
  local severity = vim.diagnostic.severity
  local state = actions.condition(
    counts[severity.ERROR] or 0,
    counts[severity.WARN] or 0,
    vim.bo.modified,
    saved == vim.api.nvim_get_current_buf()
  )
  -- a calm buffer needs no word: the mode badge at the other end of the bar already speaks for it
  local compact = state == "fine" or vim.o.columns < (surface.compact and 100 or 130)
  local text, group = actions.instrument(surface, state, progress or 1, compact)
  if surface.compact and vim.o.columns < 72 then
    text = surface.mark
  end
  return "%#" .. group .. "#" .. text .. "%*"
end

local function reset()
  if running then
    running:stop()
  end
  running, saved, progress = nil, nil, nil
  require("yggdrasil.utils").refresh_statusline()
end

local function written(ev)
  reset()
  if ev.buf ~= vim.api.nvim_get_current_buf() or vim.bo[ev.buf].buftype ~= "" then
    return
  end
  if not require("yggdrasil.skin").presentation().surface then
    return
  end
  saved = ev.buf
  running = require("yggdrasil.motion").tween({
    duration = 1200,
    easing = "out_cubic",
    on_frame = function(t)
      progress = t
      require("yggdrasil.utils").refresh_statusline()
    end,
    on_done = reset,
  })
end

--- Tracks condition changes without keeping an ambient timer alive.
---@param group integer
function M.setup(group)
  vim.api.nvim_create_autocmd({ "DiagnosticChanged", "TextChanged", "TextChangedI", "BufEnter" }, {
    group = group,
    callback = function()
      require("yggdrasil.utils").refresh_statusline()
    end,
  })
  vim.api.nvim_create_autocmd("BufWritePost", { group = group, callback = written })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilMotion", "YggdrasilRegionSettled", "YggdrasilFranchise" },
    callback = reset,
  })
end

return M
