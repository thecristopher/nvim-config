-- How long Ghostty as a whole has gone without a key, so every nvim in its tabs rests at the same
-- moment instead of each one counting its own keys. Asked in the background only when a rest may be
-- near and when this nvim loses the focus, macOS only (osascript ships with it).
local actions = require("yggdrasil.rest.actions")

local M = {}

-- the app in front and the seconds since the last key down (CGEventType 10) in one call, the
-- mouse is left out on purpose
local PROBE = 'ObjC.import("CoreGraphics"); ObjC.import("AppKit"); '
  .. '$.NSWorkspace.sharedWorkspace.frontmostApplication.bundleIdentifier.js + " " + '
  .. "$.CGEventSourceSecondsSinceLastEventType(1, 10)"

local active_at = nil
local asking = false
-- when a probe last saw Ghostty in front, nil once one saw it behind
local front_at = nil

--- Tells whether this nvim runs inside Ghostty on macOS, where the probe can answer.
---@return boolean
function M.available()
  return vim.env.TERM_PROGRAM == "ghostty" and vim.fn.has("mac") == 1
end

--- Asks Ghostty's state in the background, the answer lands for the next idle().
function M.refresh()
  if asking then
    return
  end
  asking = true
  vim.system({ "osascript", "-l", "JavaScript", "-e", PROBE }, { text = true }, function(result)
    asking = false
    local probe = result.code == 0 and actions.parse_probe(result.stdout or "") or nil
    if probe then
      local now = vim.uv.now()
      active_at = actions.ghostty_active_at(probe, active_at, now, front_at and now - front_at)
      front_at = probe.front and now or nil
    end
  end)
end

--- Milliseconds since Ghostty last saw a key, nil until the first probe answers.
---@return integer|nil
function M.idle()
  return active_at and vim.uv.now() - active_at or nil
end

return M
