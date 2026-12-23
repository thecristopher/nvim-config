-- Local listening history and favorites. Replay is an explicit picker action.
local utils = require("yggdrasil.utils")
local actions = require("yggdrasil.music.actions")
local history = require("yggdrasil.music.actions.history")
local state = require("yggdrasil.state")
local root = vim.fn.stdpath("state")
local favorites = root .. "/yggdrasil_favorites.json"
local plays = root .. "/yggdrasil_music.json"
local M = {}

local function year()
  return tostring(os.date("%Y"))
end

function M.count(key, track)
  local when, at = year(), os.time()
  state.update(plays, function(data)
    return history.record(data, when, key, track, at)
  end)
end

function M.toggle(track, done)
  local added
  local key = assert(actions.track_key(track))
  state.update(favorites, function(saved)
    added = not saved[key]
    if saved[key] then
      saved[key] = nil
    else
      saved[key] = {
        artist = track.artist,
        title = track.title,
        album = track.album,
        id = track.id,
        kind = track.kind,
      }
    end
    return saved
  end, function(ok)
    if not ok then
      vim.notify("Could not save music favorites", vim.log.levels.WARN, { title = "Music" })
    elseif done then
      done(added)
    end
  end)
end

function M.info(track)
  local key = assert(actions.track_key(track))
  local saved = utils.read_json_state(favorites) or {}
  local records = utils.read_json_state(plays) or {}
  local entry = (records[year()] or {})[key]
  local count = entry and entry.plays or 0
  return saved[key] ~= nil, ("%d %s this year"):format(count, count == 1 and "play" or "plays")
end

function M.pick(only_favorites, source)
  local records = utils.read_json_state(plays) or {}
  local saved = utils.read_json_state(favorites) or {}
  local rows = history.rows(records[year()] or {}, saved, only_favorites)
  local prompt = only_favorites and "Favorites" or year() .. " listening history"
  if #rows == 0 then
    return vim.notify(prompt .. " is empty", vim.log.levels.INFO, { title = "Music" })
  end
  vim.ui.select(rows, {
    prompt = prompt .. (source and " · play" or " · copy title"),
    format_item = function(item)
      return ("%s %3d  %s"):format(item.favorite and "♥" or " ", item.plays, item.label)
    end,
  }, function(item)
    if item and source then
      require("yggdrasil.music.service").run("play", item.song, source)
    elseif item then
      vim.fn.setreg('"', item.label)
    end
  end)
end
return M
