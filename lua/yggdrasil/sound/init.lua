-- Plays the franchise's sounds from sounds/<franchise>/<event>.wav (or mp3, aiff, m4a, ogg). A world
-- brings its own in sounds/<franchise>/worlds/<region>/, which win while you are in it.
-- On macOS a resident player (yggdrasil/sound/player.lua) plays them at once, afplay is the fallback.
-- Sounds travel on two channels: the HUD's, where each sound replaces the last one, and the
-- moments', where a bigger moment cuts a smaller one and a smaller one stays quiet. The character's
-- spoken lines (yggdrasil/voice) have a third one of their own, over both, and with several nvims open
-- only the one used last speaks (yggdrasil/sound/holder.lua). Nothing plays while nvim is out of focus,
-- except a :Sound preview. A missing file stays quiet, vim.g.yggdrasil_sound = false silences
-- everything.
local actions = require("yggdrasil.sound.actions")
local holder = require("yggdrasil.sound.holder")
local player = require("yggdrasil.sound.player")
local speaking = require("yggdrasil.sound.speaking")

local mixer = require("yggdrasil.sound.mixer")
local M = {}

local last_played = {}
local last_file = {}
-- what each channel is playing right now: { event, channel, process or resident, done }
local channels = {}
local focused = true
-- every sound gets its own number, so the player can say which one is over
local sounds = 0

local function folder()
  return require("yggdrasil.utils").root() .. "/sounds/" .. require("yggdrasil.franchise").name()
end

-- the file for an event: the region's own first, then the one every world shares
local function find(event, shared)
  local list = require("yggdrasil.utils").list_dir
  local region = not shared and require("yggdrasil.themes").current().name
  local places = actions.places(folder(), region or nil)
  for _, place in ipairs(places) do
    local file = actions.pick(list(place), event, math.random, last_file[event])
    if file then
      return file, place .. "/" .. file
    end
  end
end

local function executable(name)
  return vim.fn.executable(name) == 1
end

local function silenced(opts)
  if vim.g.yggdrasil_sound == false or #vim.api.nvim_list_uis() == 0 then
    return true
  end
  return not focused and not opts.force
end

-- a spoken line also needs this nvim to be the one in use and nobody else speaking, so two nvims, or
-- one and Claude's hook, never talk at once
local function voice_silenced(opts)
  return silenced(opts or {})
    or mixer.gain("voice") == 0
    or not holder.holds()
    or speaking.elsewhere()
end

local function stop(entry)
  if not entry or entry.done then
    return
  end
  if entry.resident then
    player.stop(entry.channel)
  elseif entry.process then
    pcall(entry.process.kill, entry.process, 15)
  end
end

-- the event still sounding on a channel, nil once its player is gone
local function sounding(channel)
  local entry = channels[channel]
  return entry and not entry.done and entry.event or nil
end

local function start(event, file, command, channel, on_done)
  channel = channel or actions.channel(event)
  local entry = { event = event, channel = channel }
  sounds = sounds + 1
  -- afplay's exit lands in a fast callback, so the caller hears about it on the main loop
  local function over()
    entry.done = true
    if on_done then
      vim.schedule(on_done)
    end
  end
  if player.play(channel, sounds, file, over, mixer.gain(event)) then
    entry.resident = true
  else
    local started, process = pcall(vim.system, command, { detach = true }, over)
    if not started then
      return nil
    end
    entry.process = process
  end
  channels[channel] = entry
  -- callers keep this to cut a long sound short, and it only ever cuts its own
  return {
    kill = function()
      if channels[channel] == entry then
        stop(entry)
      end
    end,
  }
end

--- Plays the sound for an event, if the franchise has one and its channel lets it.
---@param event string one of actions.EVENTS
---@param opts? { force?: boolean, shared?: boolean, on_done?: fun() } force plays even while nvim is
---out of focus (previews), shared skips the world's own sound for the franchise's, on_done is called once the sound is over, ended on its own or cut, never when it did
---not start
---@return { kill: fun() }|nil playing cuts this sound short while it still plays
function M.play(event, opts)
  opts = opts or {}
  if silenced(opts) or mixer.gain(event) == 0 then
    return
  end
  local now = vim.uv.now()
  if last_played[event] and now - last_played[event] < actions.debounce_ms(event) then
    return
  end
  local play, cut = actions.arbitrate(event, sounding(actions.channel(event)))
  if not play then
    return
  end
  local file, path = find(event, opts.shared)
  local command = path and actions.command(path, executable, mixer.gain(event))
  if not path or not (player.ready() or command) then
    return
  end
  if cut then
    stop(channels[actions.channel(event)])
  end
  last_played[event], last_file[event] = now, file
  return start(event, path, command, nil, opts.on_done)
end

local function announce(pattern)
  vim.api.nvim_exec_autocmds("User", { pattern = pattern, modeline = false })
end

--- Plays a character's spoken line on the voice channel, over the moments and the HUD, cutting
--- the line said before it so two never talk at once.
---@param path string absolute path of the clip
---@param on_done? fun() called once the line is over, ended on its own or cut, never when it did
---not start
---@param opts? { force?: boolean } force speaks out of focus too, for a call back meant to reach
---you in another app
---@return { kill: fun() }|nil playing nil when sound is off, out of focus, another nvim holds
---the voice or nothing can play it
function M.speak(path, on_done, opts)
  if voice_silenced(opts) then
    return nil
  end
  local command = actions.command(path, executable, mixer.gain("voice"))
  if not (player.ready() or command) or not speaking.claim() then
    return nil
  end
  stop(channels.voice)
  local playing = start("voice", path, command, "voice", function()
    -- a line cut by the next one ends after that one started, which has the word now
    if not M.speaking() then
      speaking.release()
    end
    announce("YggdrasilVoiceEnded")
    if on_done then
      on_done()
    end
  end)
  if playing then
    -- the music steps back while a character speaks (yggdrasil/music/duck)
    announce("YggdrasilVoiceStarted")
  else
    speaking.release()
  end
  return playing
end

---Whether a spoken line would be heard right now: sound is on, a screen is attached, nvim has
---focus and no other nvim was used after it.
---@param opts? { force?: boolean } force asks about a line that speaks out of focus too
---@return boolean
function M.audible(opts)
  return not voice_silenced(opts)
end

---Whether a character's spoken line is still playing.
---@return boolean
function M.speaking()
  return sounding("voice") ~= nil
end

---@return string the folder of the franchise's sounds
function M.folder()
  return folder()
end

--- Plays the first of the events the franchise has a file for, so each franchise can bring its own.
---@param events string[] in order of preference
---@return { kill: fun() }|nil playing
function M.play_first(events)
  local files = require("yggdrasil.utils").list_dir(folder())
  local event = actions.first_available(files, events)
  return event and M.play(event) or nil
end

function M.setup()
  mixer.setup(function()
    for channel, entry in pairs(channels) do
      if not entry.done then
        local gain = mixer.gain(entry.event)
        if gain == 0 then
          stop(entry)
        elseif entry.resident then
          player.volume(channel, gain)
        end
      end
    end
  end)
  player.start()
  local group = vim.api.nvim_create_augroup("yggdrasil_sound", { clear = true })
  vim.api.nvim_create_autocmd("FocusLost", {
    group = group,
    callback = function()
      focused = false
    end,
  })
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      focused = true
      holder.claim()
    end,
  })
  -- the nvim just opened is the one in use
  if #vim.api.nvim_list_uis() > 0 then
    holder.claim()
  end
  vim.api.nvim_create_autocmd("UIEnter", { group = group, callback = holder.claim })
  -- a terminal inside nvim (Claude's panel) can swallow or swap the focus events, and a key
  -- typed in nvim is proof enough that it has the focus. Keys a plugin feeds prove nothing
  vim.on_key(function(_, typed)
    if holder.on_key(vim.fn.keytrans(typed or "")) then
      focused = true
    end
  end, vim.api.nvim_create_namespace("yggdrasil_sound_focus"))
  vim.api.nvim_create_user_command("Sound", function(cmd)
    -- a preview, so it plays even right after the same event fired and over anything playing
    last_played[cmd.args] = nil
    stop(channels[actions.channel(cmd.args)])
    channels[actions.channel(cmd.args)] = nil
    M.play(cmd.args, { force = true })
  end, {
    nargs = 1,
    complete = function()
      return actions.EVENTS
    end,
    desc = "Play one of the franchise's sounds",
  })
end

return M
