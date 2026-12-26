-- Commands for the active player. Track metadata travels as arguments, never as script source.
local M = {}
local scripts = {
  save = [[
set t to current track
if name of t is not songName or artist of t is not singer or album of t is not recordName then return "changed"
set favorited of t to true
if not (favorited of t) then return "failed"
if exists (some track of library playlist 1 whose name is songName and artist is singer and album is recordName) then return "saved"
return "favorite"]],
  play = [[
set matchesList to (every track of library playlist 1 whose name is songName and artist is singer)
repeat with t in matchesList
  if recordName is "" or album of t is recordName then
    play t
    return "ok"
  end if
end repeat
return "missing"]],
  shuffle = "set shuffle enabled to not (shuffle enabled)",
  cycle = [[
if song repeat is off then
  set song repeat to one
else if song repeat is one then
  set song repeat to all
else
  set song repeat to off
end if]],
  volume = "set sound volume to (item 4 of argv as integer)",
  seek = "set player position to (item 4 of argv as integer)",
  playlist = [[
if player state is paused then return "busy"
if player state is playing then
  if singer is "" then return "busy"
  if name of current playlist is not singer then return "busy"
  if singer is songName then return "unchanged"
end if
play playlist songName]],
  browse = [[
set namesList to name of every track of library playlist 1
set artistList to artist of every track of library playlist 1
set albumList to album of every track of library playlist 1
set outputLines to {}
repeat with i from 1 to count namesList
  set end of outputLines to (item i of namesList) & tab & (item i of artistList) & tab & (item i of albumList)
end repeat
set AppleScript's text item delimiters to linefeed
return outputLines as text]],
}
local wrapper = [[on run argv
if application "Music" is not running then return "closed"
set songName to item 1 of argv
set singer to item 2 of argv
set recordName to item 3 of argv
tell application "Music"
%s
end tell
return "ok"
end run]]

--- Build a Music.app request without starting a closed player.
---@param action string
---@param track table
---@param value? integer
---@return string[]|nil
function M.apple(action, track, value)
  if scripts[action] then
    return {
      "osascript",
      "-e",
      wrapper:format(scripts[action]),
      "--",
      track.title or "",
      track.artist or "",
      track.album or "",
      tostring(value or 0),
    }
  end
end

--- Build a request to the local Cider v2 API.
---@param route string
---@param method string
---@param body? table
---@return CurlCommand
function M.cider(route, method, body)
  local cmd = { "curl", "-sS", "--max-time", "5", "-X", method, "-w", "\n%{http_code}" }
  local token = vim.g.yggdrasil_cider_token
  if token and token ~= "" then
    local curl = require("yggdrasil.utils.curl")
    vim.list_extend(cmd, curl.FROM_STDIN)
    cmd.stdin = curl.config({ "apptoken: " .. token })
  end
  if body then
    vim.list_extend(
      cmd,
      { "-H", "Content-Type: application/json", "--data", vim.json.encode(body) }
    )
  end
  table.insert(cmd, "http://127.0.0.1:10767/api/v2/" .. route)
  return cmd
end

--- Decode a Cider resource into the same shape used for local history.
---@param item table
---@return table|nil
function M.song(item)
  if type(item) ~= "table" then
    return
  end
  local resource = item.track or item
  if type(resource) ~= "table" then
    return
  end
  local info = resource.attributes or resource
  if type(info) ~= "table" or type(info.name) ~= "string" then
    return
  end
  local params = type(info.playParams) == "table" and info.playParams or {}
  return {
    title = info.name,
    artist = info.artistName or "",
    album = info.albumName or "",
    id = params.catalogId or params.id or resource.id,
    kind = params.catalogId and "songs" or resource.type,
  }
end

--- Decode a Cider playback snapshot and its clock.
---@param data table
---@return table|nil
function M.snapshot(data)
  if data.state == "stopped" then
    return
  end
  local item = data.nowPlaying
  local track = M.song(item)
  if not track then
    return
  end
  local clock = type(data.time) == "table" and data.time or {}
  track.playing = data.state == "playing"
  track.position = tonumber(clock.currentTime)
  track.duration = tonumber(clock.duration)
    or (tonumber(item.durationInMillis) and item.durationInMillis / 1000)
  if type(item.artwork) == "table" and type(item.artwork.url) == "string" then
    track.cover = require("yggdrasil.music.actions").cover_url(item.artwork.url, 300)
  end
  return track
end

--- Convert a library page or queue into selectable songs.
---@param data table|string
---@param queue boolean
---@return table[]
function M.rows(data, queue)
  local rows = {}
  if type(data) == "string" then
    for line in data:gmatch("[^\n]+") do
      local title, artist, album = line:match("^([^\t]+)\t([^\t]*)\t(.*)$")
      if title then
        table.insert(rows, { title = title, artist = artist, album = album })
      end
    end
    return rows
  end
  for i, item in ipairs(data.items or {}) do
    local song = M.song(item)
    if song then
      if queue then
        song.index = i - 1
      end
      table.insert(rows, song)
    end
  end
  return rows
end
return M
