-- Ducking: the music steps back while a character speaks and comes back once they are done.
-- Apple Music on macOS only, its volume goes from 0 to 100. Pure building and math only.
local M = {}

-- low enough for the voice to sit over it, high enough that the song is still there
M.RATIO = 0.3
-- a voice cut by the next one should not let the music swell between them
M.RESTORE_DELAY_MS = 400
M.RESTORE_STEPS = 5
M.RESTORE_STEP_MS = 120

local GET_VOLUME =
  'if application "Music" is running then tell application "Music" to get sound volume'
local SET_VOLUME =
  'if application "Music" is running then tell application "Music" to set sound volume to %d'

--- Builds the osascript call that reads Music.app's volume, empty when it is closed.
---@return string[]
function M.volume_command()
  return { "osascript", "-e", GET_VOLUME }
end

--- Builds the osascript call that sets Music.app's volume, ignored when it is closed.
---@param volume integer 0 to 100
---@return string[]
function M.set_volume_command(volume)
  return { "osascript", "-e", SET_VOLUME:format(volume) }
end

--- Reads the answer of the volume script.
---@param stdout string|nil
---@return integer|nil volume (nil when Music.app is closed or answered nonsense)
function M.parse_volume(stdout)
  local volume = tonumber(vim.trim(stdout or ""))
  if not volume or volume < 0 or volume > 100 then
    return nil
  end
  return math.floor(volume)
end

--- The volume the music drops to under a voice.
---@param volume integer the volume before the voice
---@return integer
function M.lowered(volume)
  return math.floor(volume * M.RATIO + 0.5)
end

---@class DuckRecord what the music was lowered from, shared by every editor through state
---@field original? integer
---@field lowered? integer
---@field pid? integer the editor that brings it back

--- Whether a record is one its editor still answers for.
---@param record DuckRecord|nil
---@param alive fun(pid: integer): boolean
---@return boolean
function M.live(record, alive)
  if not record or not tonumber(record.original) then
    return false
  end
  local pid = tonumber(record.pid)
  return pid ~= nil and alive(pid)
end

--- Whether the music is still as low as an editor that is gone left it. Any other volume is yours.
---@param record DuckRecord|nil
---@param volume integer the volume now
---@param alive fun(pid: integer): boolean
---@return boolean
function M.abandoned(record, volume, alive)
  return record ~= nil
    and tonumber(record.original) ~= nil
    and not M.live(record, alive)
    and volume == record.lowered
end

--- The record of an editor about to lower the music. Music already lowered keeps the volume it came
--- from, and the last editor to need it low is the one that brings it back.
---@param record DuckRecord|nil the one in state
---@param volume integer the volume now
---@param pid integer this editor
---@param alive fun(pid: integer): boolean
---@return DuckRecord
function M.take(record, volume, pid, alive)
  local kept = M.live(record, alive) or M.abandoned(record, volume, alive)
  local original = kept and record and record.original or volume
  return { original = original, lowered = M.lowered(original), pid = pid }
end

--- The volumes the music climbs through on its way back, ending exactly where it was.
---@param from integer the lowered volume
---@param to integer the volume before the voice
---@param steps integer
---@return integer[]
function M.ramp(from, to, steps)
  local volumes = {}
  for step = 1, steps do
    volumes[step] = math.floor(from + (to - from) * step / steps + 0.5)
  end
  return volumes
end

return M
