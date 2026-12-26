-- Which file a sound event plays and which program plays it. Pure logic only.
local M = {}

M.EXTENSIONS = { wav = true, mp3 = true, aiff = true, m4a = true, ogg = true }

-- default gain, before mixer adjustments
M.VOLUME = 0.6

-- every moment that can make a sound, the file name is the event, variants add _1, _2...
M.EVENTS = {
  "title",
  "door",
  "fog",
  "portal",
  "rest",
  "boss",
  "merchant",
  "felled",
  "great",
  "died",
  "grace",
  "cleansed",
  "region",
  "zone",
  "phantom",
  "continue",
  "summon",
  "comfort",
  "expedition",
  "trophy",
  "bought",
  "welcome",
  "weapon",
  "hud_open",
  "hud_close",
  "hud_move",
  "hud_select",
  "hud_back",
  "hud_tab",
  "hud_page",
  "hud_menu",
  "hud_use",
  "hud_check",
  "hud_combine",
  "save",
  "yank",
  "typing",
  "branch",
  "pulled",
  "pushed",
  "stash",
  "unstash",
  "undo",
  "accessing",
  "accessed",
  "map",
  "files",
}

--- How long an event stays quiet after playing, so a burst of the same moment is one sound.
--- Inventory sounds follow every keypress, the rest are moments that should not echo.
---@param event string
---@return integer milliseconds
function M.debounce_ms(event)
  if event:match("^hud_") then
    return 60
  end
  return 400
end

local function event_of(file)
  local stem, extension = file:match("^(.+)%.(%w+)$")
  if not stem or not M.EXTENSIONS[extension:lower()] then
    return nil
  end
  return (stem:gsub("_%d+$", ""))
end

--- Lists the files that belong to an event: "died.wav" and its variants like "died_2.mp3".
---@param files string[] file names in the franchise's sound folder
---@param event string
---@return string[]
function M.candidates(files, event)
  return vim.tbl_filter(function(file)
    return event_of(file) == event
  end, files)
end

--- Picks one of the event's files, never the one that played last time when there are several.
---@param files string[]
---@param event string
---@param rand fun(n: integer): integer returns 1..n
---@param last string|nil the file this event played last time
---@return string|nil
function M.pick(files, event, rand, last)
  local candidates = M.candidates(files, event)
  table.sort(candidates)
  if #candidates > 1 and last then
    candidates = vim.tbl_filter(function(file)
      return file ~= last
    end, candidates)
  end
  if #candidates == 0 then
    return nil
  end
  return candidates[rand(#candidates)]
end

--- The folders a sound is looked for in, the world's own before the franchise's.
---@param folder string the franchise's sounds
---@param region string|nil the region in use, nil to leave the worlds out
---@return string[]
function M.places(folder, region)
  return region and { folder .. "/worlds/" .. region, folder } or { folder }
end

-- how much a moment weighs: a bigger one cuts a smaller one short, a smaller one waits its turn
-- by staying quiet. Anything not listed weighs 1
M.WEIGHT = {
  died = 6,
  felled = 5,
  great = 5,
  boss = 4,
  title = 3,
  rest = 3,
  grace = 3,
  cleansed = 3,
  door = 3,
  fog = 3,
  portal = 3,
  merchant = 2,
  welcome = 2,
  bought = 2,
  weapon = 2,
  expedition = 2,
  pushed = 2,
  map = 2,
  files = 2,
  accessing = 2,
  accessed = 2,
}

--- The channel an event plays on: every HUD sound shares one, every other moment the other.
---@param event string
---@return "hud"|"moment"
function M.channel(event)
  return event:match("^hud_") and "hud" or "moment"
end

--- How much a moment weighs against another, see M.WEIGHT.
---@param event string
---@return integer
function M.weight(event)
  return M.WEIGHT[event] or 1
end

--- Decides whether an event plays over what its channel is playing, and whether that gets cut.
--- A HUD sound always replaces the last one, so holding a key ticks instead of buzzing. A moment
--- plays when the channel is quiet or it weighs at least as much as the one playing, cutting it.
---@param event string
---@param playing string|nil the event still playing on the same channel
---@return boolean play, boolean cut
function M.arbitrate(event, playing)
  if not playing then
    return true, false
  end
  if M.channel(event) == "hud" or M.weight(event) >= M.weight(playing) then
    return true, true
  end
  return false, false
end

--- The first event with at least one file, nil when none of them has any.
---@param files string[] file names in the franchise's sound folder
---@param events string[] in order of preference
---@return string|nil
function M.first_available(files, events)
  for _, event in ipairs(events) do
    if #M.candidates(files, event) > 0 then
      return event
    end
  end
  return nil
end

--- The line that asks the resident player (yggdrasil/sound/player.swift) to play a file on a channel.
---@param channel string
---@param token integer|string tells this sound apart from the next one on the channel
---@param file string absolute path
---@param gain? number
---@return string
function M.player_line(channel, token, file, gain)
  return ("play %s %s %s %s\n"):format(channel, token, gain or M.VOLUME, file)
end

--- Reads the sounds the resident player says are over, from whatever chunk of its output arrived.
---@param chunk string
---@return { channel: string, token: string }[]
function M.finished(chunk)
  local over = {}
  for channel, token in chunk:gmatch("done (%S+) (%S+)") do
    over[#over + 1] = { channel = channel, token = token }
  end
  return over
end

--- Whether the resident player has to be compiled again: never built, or older than its source.
---@param source_mtime integer|nil
---@param binary_mtime integer|nil
---@return boolean
function M.needs_build(source_mtime, binary_mtime)
  return binary_mtime == nil or (source_mtime or 0) > binary_mtime
end

--- Builds the command that plays a file with the first player found.
---@param file string absolute path
---@param executable fun(name: string): boolean
---@param gain? number
---@return string[]|nil command (nil when no player is installed)
function M.command(file, executable, gain)
  gain = gain or M.VOLUME
  if executable("afplay") then
    return { "afplay", "-v", tostring(gain), file }
  end
  if executable("paplay") then
    -- paplay counts volume from 0 to 65536
    return { "paplay", "--volume=" .. math.floor(65536 * gain), file }
  end
  if executable("ffplay") then
    local volume = tostring(math.floor(100 * gain))
    return { "ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", "-volume", volume, file }
  end
  return nil
end

--- Tells whether this nvim holds the voice: it was the last one used, or the one that was is gone.
--- With several nvims open only the one in use speaks, so their voices never pile up.
---@param holder integer|nil pid written by the nvim that was used last, nil when none wrote it
---@param self_pid integer this nvim's pid
---@param alive fun(pid: integer): boolean whether a process still runs
---@return boolean
function M.holds_voice(holder, self_pid, alive)
  if not holder or holder == self_pid then
    return true
  end
  return not alive(holder)
end

-- the longest a spoken line is waited for, should nobody say it is over
M.LINE_S = 30

--- Whether another process is saying a line.
---@param stamp { pid?: integer, until?: integer }|nil what the last one to speak wrote
---@param self_pid integer
---@param now integer epoch seconds
---@param alive fun(pid: integer): boolean
---@return boolean
function M.speaks_elsewhere(stamp, self_pid, now, alive)
  local pid = stamp and tonumber(stamp.pid)
  local over = stamp and tonumber(stamp["until"])
  if not pid or not over or pid == self_pid then
    return false
  end
  return now < over and alive(pid)
end

--- Tells whether a key proves the person is using this nvim. Keys a plugin feeds come with nothing
--- typed, and the wheel or a hover reach a split under the mouse without anyone working in it.
---@param typed string the key as typed, through keytrans, empty when nothing was typed
---@return boolean
function M.proves_use(typed)
  if typed == "" then
    return false
  end
  return not (typed:find("^<.*ScrollWheel") or typed:find("^<.*MouseMove>"))
end

return M
