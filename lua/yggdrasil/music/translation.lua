-- Lyrics translated for the now playing panel: Claude headless translates a song's lyrics once,
-- in the background, and the answer is kept in state per song and language. A song already in the
-- language is remembered as such, so it is never asked again. Nothing shows until the answer lands.
-- `vim.g.yggdrasil_lyrics_translation = false` turns it off, `vim.g.yggdrasil_lyrics_language`
-- picks the language ("es" by default).
local actions = require("yggdrasil.music.actions.translation")

local M = {}

-- songs asked during this session, so a song skipped and played again is not asked twice
local asking = {}
-- songs whose answer failed, tried again only in a later session
local failed = {}

local function cache_file(name)
  local dir = vim.fn.stdpath("state") .. "/yggdrasil/translations"
  vim.fn.mkdir(dir, "p")
  return dir .. "/" .. name .. ".json"
end

-- false for a song already in the language, a table of translations, nil when never asked
local function read_cache(file)
  local stored = require("yggdrasil.utils").read_json_state(file)
  if not stored then
    return nil
  end
  if stored.same then
    return false
  end
  return type(stored.lines) == "table" and stored.lines or nil
end

local function write_cache(file, translations)
  local stored = translations and { lines = translations } or { same = true }
  require("yggdrasil.utils").write_state(file, { vim.json.encode(stored) })
end

--- Finds the translation of a song's synced lyrics, asking Claude the first time it is heard.
---@param key string the song's track_key
---@param lyrics table lyrics from yggdrasil/music/lyrics
---@param on_done fun(translations: table<string, string>|false) called only when there is an answer
function M.fetch(key, lyrics, on_done)
  if not actions.enabled(vim.g) or type(lyrics) ~= "table" or lyrics.kind ~= "synced" then
    return
  end
  local code = actions.language(vim.g)
  local file = cache_file(actions.name(key, code))
  local known = read_cache(file)
  if known ~= nil then
    return on_done(known)
  end
  if asking[file] then
    return table.insert(asking[file], on_done)
  end
  if failed[file] then
    return
  end
  local texts = actions.unique_lines(lyrics.lines)
  if #texts == 0 then
    return
  end
  asking[file] = { on_done }
  require("yggdrasil.claude").run(actions.prompt(texts, code), function(result)
    local waiting = asking[file]
    asking[file] = nil
    local translations = nil
    if result.code == 0 then
      translations = actions.parse(result.stdout, texts)
    end
    if translations == nil then
      failed[file] = true
      return
    end
    write_cache(file, translations)
    for _, cb in ipairs(waiting) do
      cb(translations)
    end
  end, { quiet = true, model = require("yggdrasil.claude.actions").FAST_MODEL })
end

return M
