-- Album covers for the now playing panel: downloaded from Cider's artwork URL or saved out of
-- Apple Music, once per album, into nvim's cache.
local actions = require("yggdrasil.music.actions")

local apple = actions.apple_music(require("yggdrasil.utils").platform())

local M = {}

local pending = {}
local suffix = "." .. vim.uv.os_getpid() .. ".part"
local EXTENSIONS = { "jpg", "png", "jpeg" }

local function cache_dir()
  local dir = vim.fn.stdpath("cache") .. "/yggdrasil/music"
  vim.fn.mkdir(dir, "p")
  return dir
end

local function cached(base)
  for _, extension in ipairs(EXTENSIONS) do
    local file = base .. "." .. extension
    if vim.uv.fs_stat(file) then
      return file
    end
  end
  return nil
end

local function from_cider(track, base, on_done)
  if not track.cover then
    return on_done(nil)
  end
  local file = base .. "." .. actions.url_extension(track.cover)
  local partial = base .. suffix
  vim.system(
    { "curl", "-s", "-f", "--max-time", "5", "-o", partial, track.cover },
    {},
    vim.schedule_wrap(function(result)
      if result.code == 0 and os.rename(partial, file) then
        return on_done(file)
      end
      os.remove(partial)
      on_done(nil)
    end)
  )
end

local function from_music(base, on_done)
  if not apple then
    return on_done(nil)
  end
  -- the player tells the format only after writing, so the bytes land first and get named after
  local partial = base .. suffix
  vim.system(
    apple.cover(partial),
    { text = true },
    vim.schedule_wrap(function(result)
      local extension = result.code == 0 and actions.cover_extension(result.stdout)
      if not extension then
        os.remove(partial)
        return on_done(nil)
      end
      local file = base .. "." .. extension
      if os.rename(partial, file) then
        return on_done(file)
      end
      os.remove(partial)
      on_done(nil)
    end)
  )
end

--- Finds the cover of a track, fetching it the first time its album shows up.
---@param track table from the music actions parsers
---@param source string|nil "cider" or "music"
---@param on_done fun(file: string|nil) nil when the song has no cover
function M.fetch(track, source, on_done)
  local base = cache_dir() .. "/" .. actions.cover_name(track)
  local file = cached(base)
  if file then
    return on_done(file)
  end
  -- The tint and the panel ask for the same artwork during a song change.
  if pending[base] then
    return table.insert(pending[base], on_done)
  end
  pending[base] = { on_done }
  local function finish(path)
    local waiting = pending[base]
    pending[base] = nil
    for _, cb in ipairs(waiting) do
      cb(path)
    end
  end
  local ok = pcall(function()
    if source == "cider" then
      return from_cider(track, base, finish)
    end
    if source == "music" then
      return from_music(base, finish)
    end
    finish(nil)
  end)
  if not ok and pending[base] then
    finish(nil)
  end
end

return M
