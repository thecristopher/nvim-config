-- The songs heard while working, counted per year for the year card. The store is shaped like
-- { ["2026"] = { ["artist|title"] = { title, artist, plays } } }. Pure logic only.
local M = {}

--- Counts one more play of a song in its year.
---@param store table
---@param year string like "2026"
---@param key string the song's track_key
---@param track { title: string, artist: string, album?: string, id?: string, kind?: string }
---@param at? integer
---@return table store
function M.record(store, year, key, track, at)
  store[year] = store[year] or {}
  local entry = store[year][key] or { title = track.title, artist = track.artist, plays = 0 }
  entry.last_played = at
  entry.album, entry.id, entry.kind = track.album, track.id, track.kind
  entry.plays = entry.plays + 1
  store[year][key] = entry
  return store
end

-- how long a play lasts when the player did not say, and the slack a pause or a slow poll takes
local UNKNOWN_SECONDS = 600
local SLACK_SECONDS = 60

--- Whether another editor already counted the play going on now: the song is the last one counted
--- and it could still be the same play.
---@param store table
---@param year string like "2026"
---@param key string the song's track_key
---@param track { duration?: number }
---@param at integer epoch seconds
---@return boolean
function M.counted(store, year, key, track, at)
  local songs = store[year] or {}
  local mine = songs[key] and tonumber(songs[key].last_played)
  if not mine or at - mine > (track.duration or UNKNOWN_SECONDS) + SLACK_SECONDS then
    return false
  end
  for other, entry in pairs(songs) do
    if other ~= key and (tonumber(entry.last_played) or 0) > mine then
      return false
    end
  end
  return true
end

--- The song heard the most in a year, the first by name when two tie.
---@param store table
---@param year string like "2026"
---@return { title: string, artist: string, plays: integer }|nil
function M.top(store, year)
  local best, best_key
  for key, entry in pairs(type(store[year]) == "table" and store[year] or {}) do
    local plays = tonumber(entry.plays) or 0
    local better = not best or plays > best.plays or (plays == best.plays and key < best_key)
    if better then
      best, best_key = { title = entry.title, artist = entry.artist, plays = plays }, key
    end
  end
  return best
end

--- Most recent first. Older records without timestamps sort by name.
function M.rows(records, favorites, only_favorites)
  local rows = {}
  for key, song in pairs(only_favorites and favorites or records) do
    local record = records[key] or {}
    table.insert(rows, {
      song = song.id and song or (record.id and record or song),
      favorite = favorites[key] ~= nil,
      plays = record.plays or 0,
      at = record.last_played or 0,
      label = song.artist == "" and song.title or song.artist .. " · " .. song.title,
    })
  end
  table.sort(rows, function(a, b)
    if a.at == b.at then
      return a.label < b.label
    end
    return a.at > b.at
  end)
  return rows
end

return M
