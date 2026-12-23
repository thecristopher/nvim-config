-- Lyrics: asking LRCLIB, reading LRC timing and following the song through it. Pure logic only.
local M = {}

M.LRCLIB_URL = "https://lrclib.net/api/get"

-- singers breathe before the next line, so a verse fills most of its slot, not all of it
local SUNG_SHARE = 0.85
-- the slowest a verse is sung, so the one before a long solo does not crawl through it
local MIN_CHARS_PER_SECOND = 9

-- a beat early covers the follow tick and the repaint, so the color lands with the voice
M.LEAD_SECONDS = 0.15

-- what the ticker shows while nobody sings
M.NOTES = "♪ ♫ ♪"

--- Builds the curl call that asks LRCLIB for a song's lyrics.
---@param track { title: string, artist: string }
---@return string[]
function M.command(track)
  -- the album and duration Apple reports rarely match LRCLIB's, artist and title find more songs
  return {
    "curl",
    "-s",
    "-f",
    "--max-time",
    "5",
    "-A",
    "Yggdrasil (nvim)",
    "-G",
    "--data-urlencode",
    "artist_name=" .. track.artist,
    "--data-urlencode",
    "track_name=" .. track.title,
    M.LRCLIB_URL,
  }
end

-- peels every [mm:ss.xx] off the front of a line, one line can be sung more than once
local function stamped_line(raw)
  local times, rest = {}, raw
  while true do
    local minutes, seconds, after = rest:match("^%[(%d+):(%d+[%.:]?%d*)%](.*)$")
    if not minutes then
      break
    end
    table.insert(times, tonumber(minutes) * 60 + tonumber((seconds:gsub(":", "."))))
    rest = after
  end
  return times, vim.trim(rest)
end

-- Enhanced LRC marks the start of each word. Keep character counts for the panel sweep.
local function timed_words(raw)
  local words, marks = {}, {}
  local cursor, chars = 1, 0
  while true do
    local first, last, min, sec = raw:find("<(%d+):(%d+%.?%d*)>", cursor)
    if not first then
      break
    end
    local part = raw:sub(cursor, first - 1)
    table.insert(words, part)
    chars = chars + vim.fn.strchars(part)
    table.insert(marks, { time = tonumber(min) * 60 + tonumber(sec), chars = chars })
    cursor = last + 1
  end
  if #marks == 0 then
    return raw
  end
  table.insert(words, raw:sub(cursor))
  local text = table.concat(words)
  local leading = vim.fn.strchars(text:match("^%s*"))
  for _, mark in ipairs(marks) do
    mark.chars = math.max(0, mark.chars - leading)
  end
  return vim.trim(text), marks
end

--- Reads LRC text into lines sorted by the second they are sung, skipping tags like [ar:Name].
---@param text string|nil
---@return { time: number, text: string }[]
function M.parse_lrc(text)
  local lines = {}
  for raw in (text or ""):gmatch("[^\r\n]+") do
    local times, words = stamped_line(vim.trim(raw))
    local text_line, marks = timed_words(words)
    for _, time in ipairs(times) do
      table.insert(
        lines,
        { time = time, text = text_line, marks = marks, origin = marks and times[1] }
      )
    end
  end
  table.sort(lines, function(a, b)
    return a.time < b.time
  end)
  return lines
end

local function plain_lines(text)
  local lines = {}
  for _, line in ipairs(vim.split(text, "\r?\n")) do
    table.insert(lines, { text = vim.trim(line) })
  end
  return lines
end

--- Reads LRCLIB's answer, preferring synced lyrics over plain ones.
---@param body string|nil
---@return { kind: "synced"|"plain"|"instrumental", lines: { time: number|nil, text: string }[] }|nil lyrics, nil when the song has none
function M.parse(body)
  local ok, data = pcall(vim.json.decode, body or "")
  if not ok or type(data) ~= "table" then
    return nil
  end
  if data.instrumental == true then
    return { kind = "instrumental", lines = {} }
  end
  local synced = type(data.syncedLyrics) == "string" and M.parse_lrc(data.syncedLyrics) or {}
  if #synced > 0 then
    return { kind = "synced", lines = synced }
  end
  if type(data.plainLyrics) == "string" and vim.trim(data.plainLyrics) ~= "" then
    return { kind = "plain", lines = plain_lines(data.plainLyrics) }
  end
  return nil
end

--- Names the cached lyrics of a track.
---@param track { artist: string, title: string }
---@return string
function M.name(track)
  return "lyrics_" .. require("yggdrasil.utils").hash(track.artist .. "|" .. track.title)
end

--- Finds the synced line being sung at a moment of the song.
---@param lines { time: number }[] sorted by time
---@param elapsed number seconds into the song
---@return integer index (0 before the first line)
function M.line_at(lines, elapsed)
  local index = 0
  for i, line in ipairs(lines) do
    if line.time > elapsed then
      break
    end
    index = i
  end
  return index
end

--- Tells how much of a synced line has been sung, for the karaoke sweep.
---@param lines { time: number, text: string, marks?: {time: number, chars: integer}[], origin?: number }[] sorted by time
---@param index integer the line being sung
---@param elapsed number seconds into the song
---@param duration number|nil seconds the song lasts, closes the last line
---@return number from 0 to 1
function M.sung(lines, index, elapsed, duration)
  local line = lines[index]
  if not line then
    return 0
  end
  if line.marks and line.origin and line.text ~= "" then
    local at = elapsed - line.time + line.origin
    local active = M.line_at(line.marks, at)
    if active == 0 then
      return 0
    end
    local next_mark = line.marks[active + 1]
    return next_mark and math.min(1, next_mark.chars / vim.fn.strchars(line.text)) or 1
  end
  local next_line = lines[index + 1]
  local slot = (next_line and next_line.time or duration or math.huge) - line.time
  local span = math.min(slot * SUNG_SHARE, vim.fn.strchars(line.text) / MIN_CHARS_PER_SECOND + 0.5)
  if span <= 0 then
    return 1
  end
  return math.min(math.max((elapsed - line.time) / span, 0), 1)
end

--- The synced line the statusline ticker shows at a moment of the song.
---@param found table|false|nil lyrics from parse, false or nil when there are none
---@param elapsed number|nil seconds into the song
---@return string|nil NOTES for instrumental songs, before the first line and in silent gaps,
--- nil for plain or missing lyrics
function M.ticker_line(found, elapsed)
  if type(found) ~= "table" or not elapsed then
    return nil
  end
  if found.kind == "instrumental" then
    return M.NOTES
  end
  if found.kind ~= "synced" then
    return nil
  end
  local line = found.lines[M.line_at(found.lines, elapsed + M.LEAD_SECONDS)]
  local text = line and vim.trim(line.text or "")
  -- nobody sings here, the song's name would look like a lyric
  return text ~= "" and text or M.NOTES
end

return M
