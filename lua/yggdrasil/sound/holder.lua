-- Which nvim holds the voice when several are open: the one used last writes its pid to a file in
-- state, and only that one speaks out loud. Focus events alone are not enough, a terminal inside
-- nvim (Claude's panel) can swallow FocusLost and leave an nvim nobody looks at believing it has
-- the focus.
local actions = require("yggdrasil.sound.actions")

local M = {}

local FILE = vim.fn.stdpath("state") .. "/yggdrasil_voice_holder"
-- while typing, the file is checked at most this often, so a keypress never pays for it
local CHECK_MS = 1000

local last_check = nil

local function holder()
  local ok, lines = pcall(vim.fn.readfile, FILE, "", 1)
  return ok and tonumber(lines[1]) or nil
end

-- signal 0 only asks whether the process exists, EPERM means it does but belongs to someone else
local function alive(pid)
  local ok, _, name = vim.uv.kill(pid, 0)
  return ok == 0 or name == "EPERM"
end

--- Makes this nvim the one that speaks, unless it already is.
function M.claim()
  last_check = vim.uv.now()
  local pid = vim.fn.getpid()
  if holder() ~= pid then
    require("yggdrasil.utils").write_state(FILE, { tostring(pid) })
  end
end

--- Claims the voice for a key that proves someone is using this nvim, checking at most once per
--- CHECK_MS.
---@param typed string the key as typed, through keytrans
---@return boolean used whether the key proves someone is using this nvim
function M.on_key(typed)
  if not actions.proves_use(typed) then
    return false
  end
  if not last_check or vim.uv.now() - last_check >= CHECK_MS then
    M.claim()
  end
  return true
end

--- Tells whether this nvim is the one that speaks.
---@return boolean
function M.holds()
  return actions.holds_voice(holder(), vim.fn.getpid(), alive)
end

return M
