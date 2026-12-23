-- Only a deliberately saved recording belongs to a companion.
local M = {}
local fields = { passed = "wins", failed = "losses", commits = "commits", prs = "prs" }

--- Separate alternate albums while keeping the same recording across providers.
---@param track? table
---@return string?
function M.key(track)
  if track then
    return vim.fn.sha256(vim.json.encode({ track.artist, track.title, track.album or "" }))
  end
end

--- Edit one local playlist. Removing a recording also clears its shared designation.
---@param list table
---@param action string
---@param track table
---@param unlocked boolean
---@return boolean
function M.edit(list, action, track, unlocked)
  local id = M.key(track)
  if not id then
    return false
  end
  if action == "remove" then
    list.songs[id] = nil
    if list.shared == id then
      list.shared = nil
    end
    return true
  end
  if action == "share" then
    if not unlocked then
      return false
    end
    list.shared = id
  elseif action ~= "add" then
    return false
  end
  local item = list.songs[id] or {}
  item.title, item.artist, item.album = track.title, track.artist, track.album
  if track.id then
    item.id, item.kind = track.id, track.kind
  end
  list.songs[id] = item
  return true
end

--- Remember the outcome only for a saved song heard while it happened.
---@param list table
---@param track? table
---@param event string
---@param date string
---@param recovered boolean
---@return boolean
function M.remember(list, track, event, date, recovered)
  local song = list.songs[M.key(track)]
  local field = fields[event]
  if not track or not song or not track.playing or not field then
    return false
  end
  song[field] = (song[field] or 0) + 1
  song.date = date
  if event == "passed" or event == "failed" then
    song.trial = event == "passed" and recovered and "recovered" or event
  end
  return true
end

--- Choose a written line and an existing expression for this recording.
---@param role table
---@param list table
---@param track? table
---@return string,string
function M.reaction(role, list, track)
  local key = M.key(track)
  local song = list.songs[key]
  local words = role.words
  if not song then
    return words.taste, "happy"
  end
  if role.unlocked and list.shared == key then
    return role.stage == "devoted" and words.devoted or words.shared, "affectionate"
  end
  if song.trial then
    return words[song.trial], song.trial == "failed" and "worried" or "proud"
  end
  return words.favorite, "happy"
end

--- List the shared recording first, then sort by artist and title.
---@param list table
---@return table[]
function M.rows(list)
  local rows = {}
  for id, song in pairs(list.songs) do
    table.insert(rows, { id = id, song = song, shared = list.shared == id })
  end
  table.sort(rows, function(a, b)
    if a.shared ~= b.shared then
      return a.shared
    end
    if a.song.artist ~= b.song.artist then
      return a.song.artist < b.song.artist
    end
    if a.song.title ~= b.song.title then
      return a.song.title < b.song.title
    end
    return a.id < b.id
  end)
  return rows
end
return M
