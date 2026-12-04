-- Claude Code hook command: tells the editor Claude runs in what happened (yggdrasil/claude_ui/bridge),
-- then plays the franchise sound for the event named in the first argument (grace when a long
-- turn finishes, died when it fails, the fog wall or the door when it needs you).
-- UserPromptSubmit only stamps when the turn began. Stays quiet during an expedition, after
-- a short turn, on a burst of permission prompts and in the desk's background sessions.
-- YGGDRASIL_CLAUDE_SOUND=0 keeps it quiet.
local actions = require("yggdrasil.claude_ui.actions")
local sound = require("yggdrasil.sound.actions")

local M = {}

local function state_dir()
  local dir = vim.fn.stdpath("state") .. "/yggdrasil_claude"
  vim.fn.mkdir(dir, "p")
  return dir
end

local function read_stamp(file)
  local ok, lines = pcall(vim.fn.readfile, file, "", 1)
  return ok and actions.stamp(lines[1]) or nil
end

local function write_stamp(file, now)
  pcall(vim.fn.writefile, { tostring(now) }, file)
end

-- the hook's JSON arrives on stdin, read once for the editor and for the sound
local function input()
  local ok, data = pcall(vim.json.decode, io.read("*a") or "")
  return ok and type(data) == "table" and data or {}
end

local function play(root, event)
  local franchise = require("yggdrasil.franchise")
  local folder = ("%s/sounds/%s"):format(root, franchise.name())
  local files = require("yggdrasil.utils").list_dir(folder)
  local file = sound.pick(files, event, math.random)
  if not file then
    return
  end
  local command = sound.command(folder .. "/" .. file, function(name)
    return vim.fn.executable(name) == 1
  end)
  if command then
    pcall(vim.system, command, { detach = true })
  end
end

--- Tells the editor about a hook event and plays its sound, returning right away: the player
--- keeps going on its own.
---@param root string repo root, where sounds/ lives
---@param args string[] command line arguments, the event first
function M.run(root, args)
  local hook = args[1] or ""
  local data = input()
  local id = data.session_id
  if actions.background(id, require("yggdrasil.desk").session_ids()) then
    return
  end
  require("yggdrasil.claude_ui.bridge").hook(hook, data)
  -- tool hooks only feed the editor, so they leave before the franchise is ever loaded
  if vim.env.YGGDRASIL_CLAUDE_SOUND == "0" or not actions.SOUND_HOOKS[hook] then
    return
  end
  local now = os.time()
  local dir = state_dir()
  local turn_file = ("%s/turn_%s"):format(dir, actions.session_file(id))
  if hook == "UserPromptSubmit" then
    return write_stamp(turn_file, now)
  end
  local permission_file = dir .. "/permission"
  local ctx = {
    now = now,
    turn_started = read_stamp(turn_file),
    last_permission = read_stamp(permission_file),
    expedition_until = read_stamp(vim.fn.stdpath("state") .. "/yggdrasil_expedition"),
  }
  if hook == "Stop" or hook == "StopFailure" then
    pcall(vim.fn.delete, turn_file)
  end
  local event = actions.hook_sound(hook, require("yggdrasil.franchise").mechanic("travel"))
  if not event or not actions.should_play(hook, ctx) then
    return
  end
  if hook == "PermissionRequest" then
    write_stamp(permission_file, now)
  end
  play(root, event)
end

return M
