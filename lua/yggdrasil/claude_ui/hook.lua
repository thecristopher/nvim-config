-- Claude Code hook command: tells the editor Claude runs in what happened (yggdrasil/claude_ui/bridge),
-- then plays the franchise sound for the event named in the first argument (grace when a long
-- turn finishes, died when it fails, the fog wall or the door when it needs you).
-- UserPromptSubmit only stamps when the turn began. Stays quiet during an expedition, after
-- a short turn, on a burst of permission prompts and in the desk's background sessions.
-- Outside the editor the week's character is the one doing Claude's work: what it did counts
-- toward her arc, and she says it with a take she already has audio for, in place of the sound,
-- keeping the same calm between words as in the editor. YGGDRASIL_CLAUDE_SOUND=0 keeps it quiet, and
-- so do the editor's own Sound and Voice switches and its mixer. A headless draft the editor runs
-- (yggdrasil/claude) is nobody's turn, so its hooks do nothing.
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

local function inside_editor()
  return vim.env.NVIM ~= nil and vim.env.NVIM ~= ""
end

-- whether a switch of the editor is off, as this machine sets it or as :Yggdrasil saved it
local function switched_off(name)
  local set = vim.g["yggdrasil_" .. name]
  if set ~= nil then
    return set == false
  end
  return (require("yggdrasil.settings").state().switches or {})[name] == false
end

local function muted()
  return vim.env.YGGDRASIL_CLAUDE_SOUND == "0" or switched_off("sound")
end

-- plays a file at the volume the mixer gives an event, nil when it is down or nothing can play it
local function start_player(file, event)
  local gain = require("yggdrasil.sound.mixer").saved_gain(event)
  local command = gain > 0
    and sound.command(file, function(name)
      return vim.fn.executable(name) == 1
    end, gain)
  local ok, process = false, nil
  if command then
    ok, process = pcall(vim.system, command, { detach = true })
  end
  return ok and process or nil
end

-- says a take unless another voice is speaking, leaving the word to the player, which outlives the hook
local function say_file(file)
  local speaking = require("yggdrasil.sound.speaking")
  if not speaking.claim() then
    return false
  end
  local process = start_player(file, "voice")
  if not process then
    speaking.release()
    return false
  end
  speaking.hand_over(process.pid)
  return true
end

-- she says a moment out loud with a take already voiced, giving back the line when it plays
local function speak(found)
  if switched_off("voice") then
    return nil
  end
  local path, line = require("yggdrasil.voice.studio").cached_line(
    require("yggdrasil.themes").current(),
    found.moment,
    found.vars
  )
  if not path or not say_file(path) then
    return nil
  end
  return line or ""
end

-- the moment of Claude's work this hook carries, nil when it carries none
local function moment_of(hook, data, ctx)
  local long_turn = ctx.turn_started ~= nil and ctx.now - ctx.turn_started >= actions.LONG_TURN_S
  local event = require("yggdrasil.claude_ui.actions.bridge").payload(hook, data)
  return require("yggdrasil.summon.actions.moments").outside(event, long_turn)
end

local function expedition_on(ctx)
  return ctx.expedition_until ~= nil and ctx.now < ctx.expedition_until
end

-- the week's character takes Claude's work outside the editor: what it did counts toward her arc,
-- and she says it unless the calm, an expedition or the sound's own rules keep her quiet. True when
-- she spoke, with the line she said, so the franchise's sound stays quiet
local function as_character(hook, found, ctx, dir)
  if not found then
    return nil
  end
  local moments = require("yggdrasil.summon.actions.moments")
  pcall(require("yggdrasil.approval").tally, found.moment)
  local spoke_file = dir .. "/spoke"
  local spoke_at = read_stamp(spoke_file)
  local quiet = muted()
    or expedition_on(ctx)
    or (actions.SOUND_HOOKS[hook] and not actions.should_play(hook, ctx))
    or not moments.speaks(found.moment, spoke_at and spoke_at * 1000, ctx.now * 1000)
  local said = not quiet and speak(found) or nil
  if not said then
    return nil
  end
  write_stamp(spoke_file, ctx.now)
  if hook == "PermissionRequest" then
    write_stamp(dir .. "/permission", ctx.now)
  end
  return said
end

-- calls you back on the desktop when you look at another app, in her words when she just spoke
local function call_back(found, data, ctx, said)
  if not found then
    return
  end
  pcall(require("yggdrasil.desktop").moment, found, {
    said = said ~= "" and said or nil,
    cwd = data.cwd,
    session_id = data.session_id,
    quiet = expedition_on(ctx),
    wait = true,
  })
end

local function play(root, event)
  local franchise = require("yggdrasil.franchise")
  local folder = ("%s/sounds/%s"):format(root, franchise.name())
  local files = require("yggdrasil.utils").list_dir(folder)
  local file = sound.pick(files, event, math.random)
  if file then
    start_player(folder .. "/" .. file, event)
  end
end

-- the sound of a hook, unless it is muted or came too soon after another one
local function sound_out(root, hook, ctx, permission_file)
  if not actions.SOUND_HOOKS[hook] or muted() then
    return
  end
  local event = actions.hook_sound(hook, require("yggdrasil.franchise").mechanic("travel"))
  if not event or not actions.should_play(hook, ctx) then
    return
  end
  if hook == "PermissionRequest" then
    write_stamp(permission_file, ctx.now)
  end
  play(root, event)
end

--- Tells the editor about a hook event and plays its sound, returning right away: the player
--- keeps going on its own.
---@param root string repo root, where sounds/ lives
---@param args string[] command line arguments, the event first
function M.run(root, args)
  if vim.env.YGGDRASIL_CLAUDE_HEADLESS == "1" then
    return
  end
  local hook = args[1] or ""
  local data = input()
  local id = data.session_id
  if actions.background(id, require("yggdrasil.desk").session_ids()) then
    return
  end
  require("yggdrasil.claude_ui.bridge").hook(hook, data)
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
  local found = moment_of(hook, data, ctx)
  local said = not inside_editor() and as_character(hook, found, ctx, dir) or nil
  call_back(found, data, ctx, said)
  -- in the editor tool hooks only feed it and call back, the editor speaks for them
  if said or (not actions.SOUND_HOOKS[hook] and inside_editor()) then
    return
  end
  sound_out(root, hook, ctx, permission_file)
end

return M
