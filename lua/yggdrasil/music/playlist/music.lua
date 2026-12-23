-- Keep song metadata out of the script. Music receives only library recordings.
local M = {}
local script = [[
function run(argv) {
  const app = Application("Music")
  if (!app.running()) return JSON.stringify({error: "Open Music"})
  const request = JSON.parse(argv[0])
  const lists = app.userPlaylists
  if (request.action === "find") {
    const query = request.id ? {persistentID: request.id} : {name: request.name}
    return JSON.stringify(lists.whose(query)().map(p => ({
      id: p.persistentID(), name: p.name(), canEdit: !p.smart() && !p.genius()
    })))
  }
  if (request.action === "create") {
    const p = app.UserPlaylist({name: request.name})
    lists.push(p)
    return JSON.stringify({id: p.persistentID()})
  }
  const playlist = lists.whose({persistentID: request.id})()[0]
  if (!playlist) return JSON.stringify({error: "Playlist unavailable"})
  if (request.action === "play") {
    app.play(playlist)
    return "{}"
  }
  if (request.action === "read") {
    const tracks = playlist.tracks
    const names = tracks.name(), artists = tracks.artist(), albums = tracks.album()
    if (names.length !== artists.length || names.length !== albums.length)
      return JSON.stringify({error: "Incomplete playlist"})
    return JSON.stringify(names.map((title, i) => ({
      title, artist: artists[i] || "", album: albums[i] || ""
    })))
  }
  let skipped = 0
  const library = app.libraryPlaylists[0].tracks
  for (const song of request.songs) {
    const found = library.whose({_and: [
      {name: song.title}, {artist: song.artist}, {album: song.album || ""}
    ]})()
    if (found.length === 1) app.duplicate(found[0], {to: playlist})
    else skipped++
  }
  return JSON.stringify({skipped})
}
]]

local function call(run, action, fields)
  fields.action = action
  local output = run({ "osascript", "-l", "JavaScript", "-e", script, vim.json.encode(fields) })
  local result = vim.json.decode(output)
  assert(not result.error, result.error)
  return result
end

--- Find a Music playlist by persistent ID or exact name.
---@param run function
---@param name string
---@param id? string
---@return table[]
function M.find(run, name, id)
  return call(run, "find", { name = name, id = id })
end

--- Read all recordings before planning an append.
---@param run function
---@param id string
---@return table[]
function M.read(run, id)
  return call(run, "read", { id = id })
end

--- Append only unique library matches.
---@param run function
---@param id? string
---@param name string
---@param songs table[]
---@return string, integer
function M.write(run, id, name, songs)
  id = id or assert(call(run, "create", { name = name }).id)
  local skipped = 0
  for i = 1, #songs, 50 do
    local batch = {}
    for _, song in ipairs(vim.list_slice(songs, i, i + 49)) do
      table.insert(batch, { title = song.title, artist = song.artist, album = song.album })
    end
    skipped = skipped + call(run, "append", { id = id, songs = batch }).skipped
  end
  return id, skipped
end

--- Start playback from the linked playlist.
---@param run function
---@param id string
function M.play(run, id)
  call(run, "play", { id = id })
end
return M
