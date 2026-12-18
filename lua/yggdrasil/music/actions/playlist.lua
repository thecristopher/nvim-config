-- The playlist a focus block plays: which one the setting names for the world in use, and the
-- calls that start it in Apple Music and pause whichever player plays. Pure logic only.
local M = {}

local function named(value)
  return type(value) == "string" and vim.trim(value) ~= "" and value or nil
end

--- Picks the playlist a block plays from `vim.g.yggdrasil_expedition_playlist`: one name for every
--- world, or a table keyed by "franchise/region", region or franchise, with `default` for the rest.
---@param setting string|table|nil
---@param franchise string|nil
---@param region string|nil
---@return string|nil name nil when no playlist is set for this world
function M.pick(setting, franchise, region)
  if type(setting) ~= "table" then
    return named(setting)
  end
  -- the most precise key wins, a missing franchise or region just skips its keys
  local keys = { "default" }
  if franchise then
    table.insert(keys, 1, franchise)
  end
  if region then
    table.insert(keys, 1, region)
  end
  if franchise and region then
    table.insert(keys, 1, franchise .. "/" .. region)
  end
  for _, key in ipairs(keys) do
    local found = named(setting[key])
    if found then
      return found
    end
  end
  return nil
end

-- AppleScript reads a backslash or a quote inside a string as the end of it
local function quoted(text)
  return '"' .. text:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

--- Builds the osascript call that plays a playlist from the library in Music.app.
---@param name string
---@return string[]
function M.play_command(name)
  return {
    "osascript",
    "-e",
    ('tell application "Music" to play playlist %s'):format(quoted(name)),
  }
end

--- Builds the osascript call that pauses Music.app, ignored when it is closed.
---@return string[]
function M.music_pause_command()
  return {
    "osascript",
    "-e",
    'if application "Music" is running then tell application "Music" to pause',
  }
end

return M
