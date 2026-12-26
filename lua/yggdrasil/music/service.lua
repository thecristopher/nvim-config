-- Keep writes on the selected player even when another service is available.
local actions = require("yggdrasil.music.actions")
local commands = require("yggdrasil.music.actions.service")
local M = {}
local function warn(message)
  vim.notify(message, vim.log.levels.WARN, { title = "Music" })
end

local function execute(command, done)
  local ok = pcall(
    vim.system,
    command,
    { text = true, timeout = 15000, stdin = command.stdin },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        return warn("Player request failed or timed out")
      end
      done(result.stdout or "")
    end)
  )
  if not ok then
    warn("Could not start " .. command[1])
  end
end

local function refresh()
  vim.defer_fn(require("yggdrasil.music").poll, 400)
end

local function cider(route, method, body, done)
  execute(commands.cider(route, method, body), function(output)
    local result, status = actions.cider_answer(output)
    if not result then
      return warn(
        ("Cider v2 returned %s. Check API version and token permissions."):format(
          status or "no status"
        )
      )
    end
    local ok, json = pcall(vim.json.decode, result)
    if type(json) == "table" and (json.error or json.status == "error") then
      return warn("Cider rejected " .. route)
    end
    if not done then
      return refresh()
    end
    if method == "GET" and (not ok or type(json) ~= "table" or type(json.data) ~= "table") then
      return warn("Invalid Cider response")
    end
    done(
      ok and type(json) == "table" and json.data or {},
      type(json) == "table" and json.meta or nil
    )
  end)
end

local messages = {
  changed = "Track changed. Try again.",
  favorite = "Favorited in Music. Library entry unconfirmed. Check Add & Delete Favorite Songs in Advanced settings.",
  missing = "Song not found in the Music library",
  closed = "Open Music first",
  failed = "Music could not favorite this track",
}
local function apple(action, track, value, done)
  local cmd = commands.apple(action, track, value)
  if not cmd then
    return warn("Unavailable in Music.app")
  end
  execute(cmd, function(output)
    local status = vim.trim(output)
    if messages[status] then
      return warn(messages[status])
    end
    if status == "saved" then
      return vim.notify("In Apple Music library · " .. track.title)
    end
    if done then
      return done(output)
    end
    if status == "ok" then
      refresh()
    end
  end)
end

local function save_cider(track)
  cider("playback", "GET", nil, function(data)
    local song = commands.snapshot(data)
    if
      not song
      or song.title ~= track.title
      or song.artist ~= track.artist
      or song.album ~= track.album
      or (track.id and song.id and track.id ~= song.id)
    then
      return warn("Could not confirm the current Cider track. Try again.")
    end
    if data.nowPlaying.inLibrary == true then
      return vim.notify("Already in your library · " .. track.title)
    end
    cider("library/now-playing/add", "POST", nil, function()
      vim.notify("Cider accepted the library request · " .. track.title)
    end)
  end)
end

local function play(song, source)
  if source == "music" then
    return apple("play", song)
  end
  if song.index then
    return cider("queue/jump", "POST", { index = song.index })
  end
  if not song.id then
    return warn("No Cider ID for this recording. Search the library instead.")
  end
  cider("playback/play-item", "POST", { type = song.kind or "songs", id = tostring(song.id) })
end

local function browse(source, queue, offset)
  offset = offset or 0
  local size = queue and 200 or 100
  local function choose(data, meta)
    local rows = commands.rows(data, queue)
    if queue then
      for _, row in ipairs(rows) do
        row.index = row.index + offset
      end
    end
    if offset > 0 then
      table.insert(rows, 1, { page = offset - size, label = "Previous page" })
    end
    if meta and offset + size < (tonumber(meta.total) or 0) then
      table.insert(rows, { page = offset + size, label = "Next page" })
    end
    if #rows == 0 then
      return warn("No songs found")
    end
    vim.ui.select(rows, {
      prompt = queue and "Queue" or "Library",
      format_item = function(song)
        return song.label or song.artist .. " · " .. song.title .. " · " .. song.album
      end,
    }, function(song)
      if not song then
        return
      end
      if song.page then
        return browse(source, queue, song.page)
      end
      play(song, source)
    end)
  end
  if source == "music" then
    return apple("browse", {}, nil, choose)
  end
  local route = queue and "queue" or "library/songs"
  cider(("%s?limit=%d&offset=%d"):format(route, size, offset), "GET", nil, choose)
end

local routes = { shuffle = "playback/shuffle/toggle", cycle = "playback/repeat/toggle" }
local function control(action, track, source, value)
  if source == "music" then
    return apple(action, track, value)
  end
  if action == "save" then
    return save_cider(track)
  end
  if action == "volume" then
    return cider("audio/volume", "PATCH", { volume = value / 100 })
  end
  if action == "seek" then
    return cider("playback/seek", "POST", { position = value })
  end
  if routes[action] then
    return cider(routes[action], "POST")
  end
end

--- Run one action for the selected song and provider.
---@param action string
---@param track table
---@param source string
---@param value? number
function M.run(action, track, source, value)
  if vim.g.yggdrasil_music == false then
    return
  end
  if
    source ~= "cider" and (source ~= "music" or require("yggdrasil.utils").platform() ~= "mac")
  then
    return warn("This action requires Cider v2 or Music.app on macOS")
  end
  if action == "browse" or action == "queue" then
    return browse(source, action == "queue")
  end
  if action == "play" then
    return play(track, source)
  end
  if action == "volume" and (not value or value < 0 or value > 100) then
    return warn("Use a volume from 0 to 100")
  end
  if action == "seek" then
    if not value then
      return warn("Choose a playback position")
    end
    value = math.max(0, math.min(value, track.duration or value))
  end
  if value and (source == "music" or action == "volume") then
    value = math.floor(value)
  end
  control(action, track, source, value)
end
return M
