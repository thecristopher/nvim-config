local commands = require("yggdrasil.music.actions.service")
local actions = require("yggdrasil.music.actions")
local M = {}

local function request(run, route, body)
  local cmd = commands.cider(route, body and "POST" or "GET", body)
  cmd[4] = body and "125" or "15"
  local ok, output = pcall(run, cmd)
  if body and not ok then
    error("Check playlist before retrying")
  end
  if not ok then
    error(output)
  end
  local data, status = actions.cider_answer(output)
  if body and (not status or status == 504) then
    error("Check playlist before retrying")
  end
  assert(data, status and "Cider HTTP " .. status or "Open Cider v2")
  if data and data ~= "" then
    return vim.json.decode(data)
  end
end

local function pages(run, route, visit)
  local offset, expected = 0, nil
  repeat
    local page = request(run, ("library/%s?offset=%d&limit=100"):format(route, offset))
    local items, total = page.data.items, page.meta.total
    assert(page.meta.offset == offset and vim.islist(items), "Incomplete Cider page")
    expected = expected or total
    assert(total == expected and offset + #items <= total, "Cider library changed during sync")
    for _, item in ipairs(items) do
      visit(item)
    end
    offset = offset + #items
    assert(#items > 0 or offset == total, "Incomplete Cider library")
  until offset >= total
end

--- Collect every matching playlist so ambiguous names cannot be adopted.
---@param run function
---@param name string
---@param id? string
---@return table[]
function M.find(run, name, id)
  local matches = {}
  pages(run, "playlists", function(item)
    local info = item.attributes or item
    assert(type(item.id) == "string" and type(info.name) == "string", "Invalid playlist")
    if item.id == id or (not id and info.name == name) then
      table.insert(matches, { id = item.id, name = info.name, canEdit = info.canEdit })
    end
  end)
  return matches
end

local function song(item)
  local track = assert(commands.song(item), "Incomplete Cider track")
  if item.catalogId and item.catalogId ~= vim.NIL then
    track.id, track.kind = item.catalogId, "songs"
  end
  return track
end

--- Read every page before calculating differences.
---@param run function
---@param id string
---@return table[]
function M.read(run, id)
  local tracks = {}
  pages(run, "playlists/" .. id .. "/songs", function(item)
    table.insert(tracks, song(item))
  end)
  return tracks
end

local kinds = {
  songs = true,
  ["library-songs"] = true,
  ["music-videos"] = true,
  ["library-music-videos"] = true,
}
local function ref(track)
  if not track.id or track.id == vim.NIL then
    return
  end
  local id = tostring(track.id)
  local kind = track.kind or (id:match("^i%.") and "library-songs" or "songs")
  if kinds[kind] and id ~= "" then
    return { id = id, type = kind }
  end
end

local function references(run, songs)
  local key = require("yggdrasil.music.actions.companion").key
  local refs, missing = {}, {}
  for _, track in ipairs(songs) do
    local item = ref(track)
    if item then
      table.insert(refs, item)
    else
      missing[key(track)] = true
    end
  end
  if next(missing) then
    pages(run, "songs", function(item)
      local track = song(item)
      local hash = key(track)
      if hash and missing[hash] then
        missing[hash] = missing[hash] == true and ref(track) or "ambiguous"
      end
    end)
    for _, item in pairs(missing) do
      if type(item) == "table" then
        table.insert(refs, item)
      end
    end
  end
  return refs
end

--- Seed a playlist or append in bounded batches.
---@param run function
---@param id? string
---@param name string
---@param songs table[]
---@return string, integer
function M.write(run, id, name, songs)
  local refs = references(run, songs)
  for i = 1, math.max(#refs, 1), 100 do
    local body = { allowLibraryImport = true, tracks = vim.list_slice(refs, i, i + 99) }
    if not id then
      body.name = name
      id = assert(request(run, "playlists", body).data.id)
      assert(type(id) == "string" and id:match("^[%w._%-]+$"), "Invalid playlist ID")
    elseif #body.tracks > 0 then
      request(run, "playlists/" .. id .. "/tracks", body)
    end
  end
  return id, #songs - #refs
end

--- Queue the entire playlist.
---@param run function
---@param id string
function M.play(run, id)
  request(run, "playback/play-collection", { type = "playlists", id = id })
end
return M
