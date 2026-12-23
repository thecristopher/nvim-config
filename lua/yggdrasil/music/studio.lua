-- Per recording timing and bookmarked lyrics, independent of the downloaded lyrics cache.
local M = {}
local file = vim.fn.stdpath("state") .. "/yggdrasil_verses.json"
local cached_key, cached_offset

local function key(track)
  return vim.fn.sha256(vim.json.encode({ track.artist, track.title, track.album or "" }))
end

local function read(id)
  local data = require("yggdrasil.utils").read_json_state(file) or {}
  return data[id] or {}
end

--- Read the timing adjustment once when a recording changes.
---@param track table
---@return number seconds
function M.offset(track)
  local id = key(track)
  if cached_key ~= id then
    cached_key, cached_offset = id, (read(id).ms or 0) / 1000
  end
  return cached_offset
end

local function update(track, change)
  local id = key(track)
  require("yggdrasil.state").update(file, function(data)
    local entry = data[id] or {}
    local message = change(entry)
    data[id] = entry
    return data, message
  end, function(ok, message)
    if not ok then
      return vim.notify("Could not save lyric settings", vim.log.levels.WARN)
    end
    if cached_key == id then
      cached_key = nil
    end
    vim.notify(message, vim.log.levels.INFO, { title = track.title })
  end)
end

--- Move the lyrics ahead with a positive delta or reset with zero.
---@param track table
---@param delta integer milliseconds
function M.adjust(track, delta)
  update(track, function(entry)
    entry.ms = delta == 0 and 0 or (entry.ms or 0) + delta
    return ("Lyrics %+.2f s"):format(entry.ms / 1000)
  end)
end

local function bookmark(track, line, remove)
  update(track, function(entry)
    entry.lines = entry.lines or {}
    local id = vim.fn.sha256(vim.json.encode({ line.time or false, line.text }))
    if remove then
      entry.lines[id] = nil
      return "Verse removed"
    end
    entry.lines[id] = { text = line.text, time = line.time }
    return "Verse saved"
  end)
end

local function jump(track, source, line)
  local latest, player = require("yggdrasil.music").now_playing()
  if not latest or player ~= source or key(latest) ~= key(track) then
    return vim.notify("Song changed. Open the lyrics again.")
  end
  local seconds = math.max(0, line.time - M.offset(track))
  require("yggdrasil.music.service").run("seek", latest, source, seconds)
end

local function select_action(track, source, line, saved)
  local options = { "Copy", saved and "Remove bookmark" or "Bookmark" }
  if line.time then
    table.insert(options, 1, "Jump to verse")
  end
  vim.ui.select(options, { prompt = line.text }, function(action)
    if action == "Jump to verse" then
      return jump(track, source, line)
    end
    if action == "Copy" then
      return vim.fn.setreg('"', line.text)
    end
    if action then
      bookmark(track, line, saved)
    end
  end)
end

local function label(line)
  if not line.time then
    return line.text
  end
  return ("%02d:%02d  %s"):format(math.floor(line.time / 60), math.floor(line.time % 60), line.text)
end

--- Browse current lyrics or bookmarks even after the lyrics cache expires.
---@param track table
---@param source string
---@param found table|false|nil
---@param saved boolean
function M.pick(track, source, found, saved)
  local lines = {}
  if saved then
    lines = vim.tbl_values(read(key(track)).lines or {})
    table.sort(lines, function(a, b)
      return label(a) < label(b)
    end)
  elseif type(found) == "table" then
    lines = vim.tbl_filter(function(line)
      return line.text ~= ""
    end, found.lines)
  end
  if #lines == 0 then
    return vim.notify(saved and "No saved verses" or "No lyrics available")
  end
  vim.ui.select(lines, { prompt = track.title, format_item = label }, function(line)
    if line then
      select_action(track, source, line, saved)
    end
  end)
end
return M
