-- Lyrics translation: which lines to send, the prompt Claude reads, and reading its answer back into
-- a table from each line to its translation. Pure logic only.
local M = {}

-- what Claude answers when the song is already in the language asked for
M.SAME = "SAME"

M.DEFAULT_LANGUAGE = "es"

local LANGUAGE_NAMES = {
  es = "Spanish",
  en = "English",
  ja = "Japanese",
  fr = "French",
  pt = "Portuguese",
  it = "Italian",
  de = "German",
  ko = "Korean",
}

--- Tells whether lyrics get translated: on unless `vim.g.yggdrasil_lyrics_translation` is false.
---@param g table vim.g or a stand in
---@return boolean
function M.enabled(g)
  return g.yggdrasil_lyrics_translation ~= false
end

--- The language lyrics are translated to, a code like "es".
---@param g table vim.g or a stand in
---@return string
function M.language(g)
  local code = g.yggdrasil_lyrics_language
  return type(code) == "string" and code ~= "" and code or M.DEFAULT_LANGUAGE
end

--- Names a language for the prompt, the code itself when it is not a common one.
---@param code string
---@return string
function M.language_name(code)
  return LANGUAGE_NAMES[code] or code
end

--- The lines worth translating, each sung text once even when the chorus repeats it.
---@param lines { text: string }[]
---@return string[] texts in the order they are first sung
function M.unique_lines(lines)
  local seen, texts = {}, {}
  for _, line in ipairs(lines or {}) do
    local text = vim.trim(line.text or "")
    if text ~= "" and not seen[text] then
      seen[text] = true
      table.insert(texts, text)
    end
  end
  return texts
end

--- Builds the prompt that asks Claude to translate every line, or to answer SAME.
---@param texts string[] from unique_lines
---@param code string language code
---@return string
function M.prompt(texts, code)
  local numbered = {}
  for index, text in ipairs(texts) do
    table.insert(numbered, ("%d|%s"):format(index, text))
  end
  local language = M.language_name(code)
  return table.concat({
    ("Translate these song lyrics to %s, line by line."):format(language),
    ("If the lyrics are already in %s, answer only the word %s."):format(language, M.SAME),
    "Otherwise answer every line as its number, a pipe and the translation, like 3|text.",
    "Keep the meaning and the tone, never add notes, never merge or skip lines.",
    "Em dashes are never allowed.",
    "",
    table.concat(numbered, "\n"),
  }, "\n")
end

--- Reads Claude's answer into a table from each original line to its translation.
---@param stdout string|nil
---@param texts string[] the lines the prompt sent
---@return table<string, string>|false|nil translations false when the song is already in the
--- language and nil when the answer is unusable
function M.parse(stdout, texts)
  local answer = vim.trim(stdout or "")
  if answer == "" then
    return nil
  end
  if answer:upper() == M.SAME then
    return false
  end
  local found, count = {}, 0
  for raw in answer:gmatch("[^\r\n]+") do
    local index, text = raw:match("^%s*(%d+)%s*|%s*(.-)%s*$")
    local original = texts[tonumber(index) or 0]
    if original and text ~= "" then
      found[original] = text
      count = count + 1
    end
  end
  return count > 0 and found or nil
end

--- Names the cached translation of a song in a language.
---@param key string the song's track_key
---@param code string language code
---@return string
function M.name(key, code)
  return ("translation_%s_%s"):format(require("yggdrasil.utils").hash(key), code)
end

--- The translation of a line, nil when there is none or it says the same.
---@param translations table<string, string>|false|nil
---@param text string|nil the sung line
---@return string|nil
function M.of(translations, text)
  if type(translations) ~= "table" or not text then
    return nil
  end
  local translated = translations[vim.trim(text)]
  if not translated or translated == vim.trim(text) then
    return nil
  end
  return translated
end

return M
