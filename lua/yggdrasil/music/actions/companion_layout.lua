-- Terminal cells determine layout. Highlight offsets are UTF-8 bytes.
local fit = require("yggdrasil.ui.text").fit
local wrap = require("yggdrasil.music.actions.panel").wrap
local M = {}
local function clean(s)
  return (s:gsub("[%c]", " "))
end
local function label(song)
  if not song then
    return "Nothing playing"
  end
  return clean(song.artist == "" and song.title or song.artist .. " · " .. song.title)
end

local function line(page, left, text, group)
  local pad = (" "):rep(left)
  local value = fit(text, math.max(0, page.width - left - 2))
  table.insert(page.lines, value == "" and "" or pad .. value)
  if group and value ~= "" then
    table.insert(
      page.marks,
      { row = #page.lines - 1, col = left, stop = left + #value, group = group }
    )
  end
end

local function shared(view)
  if not view.role.unlocked then
    return "First memory required"
  end
  if view.list.shared then
    return label(view.list.songs[view.list.shared])
  end
  return "Press o to choose"
end

local function header(page, view, art, quote)
  local track = view.track
  local left = art and 23 or 2
  if art then
    page.box = { row = 0, col = 2, width = 18, height = 9 }
  end
  local playing = track and track.playing
  local state = playing and "NOW PLAYING" or track and "PAUSED" or "PLAYER IDLE"
  if art then
    line(page, 0, "")
  end
  if page.height >= 12 then
    if playing and page.width >= 20 then
      page.meter = { row = #page.lines, col = left }
    end
    line(page, left, (page.meter and "▂▄▆▃  " or "") .. state, "YggMusicKeyIcon")
  end
  line(page, left, track and clean(track.title) or "Nothing playing", "YggMusicTitle")
  if track then
    line(page, left, clean(track.artist), "YggMusicArtist")
  end
  local icon = view.list.shared and view.role.unlocked and "♥" or "♡"
  line(page, left, icon .. "  Our song   " .. shared(view), "YggMusicAlbum")
  if quote and page.height >= 10 and page.width >= 24 then
    if art then
      line(page, 0, "")
    end
    local rows = wrap("“" .. quote .. "”", page.width - left - 2)
    local room = math.min(3, page.height - #page.lines - 5)
    for i = 1, math.min(room, #rows) do
      local text = i == room and table.concat(rows, " ", i) or rows[i]
      line(page, left, text, "YggMusicLyricPlain")
    end
  end
  while art and #page.lines < page.box.height do
    line(page, 0, "")
  end
end

local function details(song, width)
  if width < 60 then
    return ("W %d  L %d  Commits %d  PRs %d"):format(
      song.wins or 0,
      song.losses or 0,
      song.commits or 0,
      song.prs or 0
    )
  end
  return ("Trials %d won / %d lost   Commits %d   PRs %d   %s"):format(
    song.wins or 0,
    song.losses or 0,
    song.commits or 0,
    song.prs or 0,
    song.date or ""
  )
end

local function status(view)
  local sync = view.list and view.list.sync
  if view.busy then
    return "Syncing"
  end
  if not sync then
    return
  end
  if sync.check then
    return "Check playlist, then S"
  end
  if sync.pending then
    return "Pending"
  end
  if (sync.skipped or 0) > 0 then
    return sync.skipped .. " local only"
  end
  return (sync.source == "cider" and "Cider" or "Music") .. " · Synced"
end

local function playlist(page, view)
  local n = #view.rows
  local caption = n == 0 and "PLAYLIST" or ("PLAYLIST    %d / %d"):format(view.index, n)
  local state = status(view)
  if state then
    caption = caption .. "    " .. state
  end
  local rule = ("─"):rep(math.max(0, page.width - vim.fn.strdisplaywidth(caption) - 6))
  line(page, 2, caption .. "  " .. rule, "YggMusicDividerGem")
  if n == 0 then
    line(page, 0, "")
    page.cursor = #page.lines + 1
    line(
      page,
      2,
      view.track and "＋  Press a to save this song" or "Load a song to start your playlist",
      "YggMusicArtist"
    )
    line(page, 0, "")
    return
  end
  local count = math.max(1, page.height - #page.lines - 2)
  local start = math.max(1, math.min(view.index - math.floor(count / 2), n - count + 1))
  page.cursor = #page.lines + 1 + view.index - start
  for i = start, math.min(n, start + count - 1) do
    local item = view.rows[i]
    local prefix = item.shared and "♥  " or ("%-3d"):format(i)
    line(
      page,
      2,
      prefix .. label(item.song),
      i == view.index and "YggMusicTitle" or "YggMusicArtist"
    )
  end
  line(page, 0, "")
  line(page, 2, details(view.rows[view.index].song, page.width), "YggMusicAlbum")
end

--- Compose a page including the exact image rectangle and selected row.
---@param view table
---@param width integer
---@param height integer
---@param file string|nil
---@param quote string|nil
---@return table
function M.build(view, width, height, file, quote)
  local page = { width = width, height = height, lines = {}, marks = {} }
  if height < 7 or width < 20 then
    line(page, 0, "Resize for music", "YggMusicTitle")
    page.cursor = 1
    return page
  end
  local art = file and width >= 58 and height >= 13
  header(page, view, art, quote)
  playlist(page, view)
  return page
end
return M
