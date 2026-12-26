-- The rest every nvim in Ghostty shares: the tab that rests or wakes writes it to a file in state,
-- and the others follow it on their next watch tick or as soon as they gain the focus. Only inside
-- Ghostty, where every tab measures the same idle: elsewhere each nvim counts its own keys, and one
-- left untouched would pull the others back into the rest right after they woke.
local actions = require("yggdrasil.rest.actions")
local ghostty = require("yggdrasil.rest.ghostty")

local M = {}

local FILE = vim.fn.stdpath("state") .. "/yggdrasil_rest"

-- changes up to this moment are already handled here, starting at launch so an old rest is ignored
local seen = 0

local function epoch_ms()
  local seconds, micros = vim.uv.gettimeofday()
  return seconds * 1000 + math.floor(micros / 1000)
end

--- Starts listening from now on, so a rest written before this nvim opened never pulls it in.
function M.start()
  seen = epoch_ms()
end

--- Tells every other nvim that this one rests or woke.
---@param resting boolean
function M.write(resting)
  if not ghostty.available() then
    return
  end
  seen = epoch_ms()
  require("yggdrasil.utils").write_state(FILE, { actions.format_shared(resting, seen) })
end

--- What this nvim should do to match the other tabs, nil when it already does or has to wait. A rest
--- it cannot follow yet stays pending, and goes away if the others wake first.
---@param resting boolean whether this nvim rests right now
---@param here { mode: string, own: integer } its mode and the milliseconds since its last key
---@return "rest"|"wake"|nil
function M.pending(resting, here)
  if not ghostty.available() or vim.fn.filereadable(FILE) == 0 then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, FILE, "", 1)
  local shared = actions.parse_shared(ok and lines[1] or nil)
  local move = actions.follow(shared, seen, resting)
  if move == "rest" and shared then
    local since = epoch_ms() - shared.at
    if not actions.may_follow({ mode = here.mode, own = here.own, since = since }) then
      return nil
    end
  end
  if shared then
    seen = math.max(seen, shared.at)
  end
  return move
end

return M
