-- The panel and command share the same controls.
local service = require("yggdrasil.music.service")
local M = {}
local keys = {
  { "+", "save", "Add to library" },
  { "/", "browse", "Search library" },
  { "Q", "queue", "Jump in queue" },
  { "H", "recent", "Play from history" },
  { "P", "favorites", "Play from favorites" },
  { "[", "back", "Back 10 seconds" },
  { "]", "forward", "Forward 10 seconds" },
  { "V", "volume", "Set volume" },
  { "s", "shuffle", "Toggle shuffle" },
  { "r", "cycle", "Cycle repeat" },
}
local function available(entry, source)
  if source == "cider" then
    return true
  end
  return source == "music"
    and require("yggdrasil.utils").platform() == "mac"
    and entry[2] ~= "queue"
end

local function run(action, track, source)
  local music = require("yggdrasil.music")
  if action == "recent" or action == "favorites" then
    return require("yggdrasil.music.library").pick(action == "favorites", source)
  end
  if action == "volume" then
    return vim.ui.input({ prompt = "Volume (0 to 100) " }, function(value)
      if value then
        service.run(action, track, source, tonumber(value))
      end
    end)
  end
  if action == "back" or action == "forward" then
    local elapsed = music.elapsed()
    if elapsed then
      service.run("seek", track, source, elapsed + (action == "back" and -10 or 10))
    end
    return
  end
  service.run(action, track, source)
end

--- Open the active player's actions.
function M.open()
  local track, source = require("yggdrasil.music").now_playing()
  if not track then
    return vim.notify("No song loaded")
  end
  local options = vim.tbl_filter(function(entry)
    return available(entry, source)
  end, keys)
  if #options == 0 then
    return vim.notify("Extended controls require Cider v2 or Music.app on macOS")
  end
  vim.ui.select(options, {
    prompt = "Music Center · " .. track.title,
    format_item = function(entry)
      return ("%s    %s"):format(entry[1], entry[3])
    end,
  }, function(entry)
    if not entry then
      return
    end
    local latest, player = require("yggdrasil.music").now_playing()
    if require("yggdrasil.music.actions").changed(track, source, latest, player) then
      return vim.notify("Playback changed. Reopen Music Center.")
    end
    run(entry[2], track, source)
  end)
end

--- Register controls local to the player.
---@param map function
---@param close function
function M.bind(map, close)
  map("C", function()
    close()
    require("yggdrasil.music.companion").open()
  end, "Companion playlist")
  map("?", function()
    close()
    M.open()
  end, "Music Center")
  for _, entry in ipairs(keys) do
    map(entry[1], function()
      local track, source = require("yggdrasil.music").now_playing()
      if not track or not available(entry, source) then
        return vim.notify("Unavailable on this player")
      end
      run(entry[2], track, source)
    end, entry[3])
  end
end
return M
