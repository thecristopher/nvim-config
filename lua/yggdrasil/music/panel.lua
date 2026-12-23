-- The now playing panel: a float above the statusline's corner with the album cover, the song, an
-- equalizer, the progress bar and the lyrics following the music, dressed by the franchise's skin.
-- `l` shows or hides the lyrics, `vim.g.yggdrasil_lyrics = false` starts with them hidden. Each
-- moving piece redraws alone in its own namespace. It closes as soon as focus leaves it.
local frame = require("yggdrasil.music.frame")
local compact = require("yggdrasil.music.actions.panel")
local studio = require("yggdrasil.music.studio")
local library = require("yggdrasil.music.library")
local layout = compact
local album = false
local ambient = false
local translated = true
local focused = true
local lyric_actions = require("yggdrasil.music.actions.lyrics")
local cover = require("yggdrasil.music.cover")
local lyrics = require("yggdrasil.music.lyrics")
local translation = require("yggdrasil.music.translation")

local M = {}

-- quick enough for the karaoke sweep to glide, it only repaints when something moved
local FOLLOW_MS = 100
local EQ_MS = 120
local PIECES = { "static", "equalizer", "progress", "lyrics" }

local namespaces = {}
for _, piece in ipairs(PIECES) do
  namespaces[piece] = vim.api.nvim_create_namespace("yggdrasil_music_" .. piece)
end

local current
local style = "bars"
local sung_line, far_line = {}, {}
-- the choice made with l holds for the session, the setting only picks how it starts
local lyrics_shown

local function showing_lyrics()
  if lyrics_shown == nil then
    lyrics_shown = vim.g.yggdrasil_lyrics ~= false
  end
  return lyrics_shown
end

local function choose()
  return compact.choose(
    vim.o.columns,
    vim.o.lines - vim.o.cmdheight - 3,
    album or ambient,
    showing_lyrics()
  )
end

function M.fits()
  return choose() ~= nil
end

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  local groups = {
    YggMusicTitle = { fg = p.yellow, bold = true },
    YggMusicArtist = { fg = p.text, bold = true },
    YggMusicAlbum = { fg = p.subtext1, italic = true },
    YggMusicAlbumIcon = { fg = p.peach },
    YggMusicKeys = { fg = p.subtext0 },
    YggMusicKeyIcon = { fg = p.peach },
    YggMusicEqLow = { fg = p.mauve },
    YggMusicEqHigh = { fg = p.yellow },
    YggMusicTime = { fg = p.subtext0 },
    YggMusicBarDone = { fg = p.yellow },
    YggMusicBarHead = { fg = p.peach, bold = true },
    YggMusicBarLeft = { fg = p.surface2 },
    YggMusicDivider = { fg = p.overlay0 },
    YggMusicDividerGem = { fg = p.yellow },
    YggMusicLyric = { fg = p.text, bold = true },
    YggMusicLyricSweep = { fg = p.yellow, bold = true },
    YggMusicLyricMark = { fg = p.peach },
    YggMusicLyricNear = { fg = p.overlay2 },
    YggMusicLyricFar = { fg = p.overlay1 },
    YggMusicLyricPlain = { fg = p.subtext1 },
    YggMusicLyricDim = { fg = p.subtext0 },
    YggMusicLyricTranslation = { fg = p.subtext0, italic = true },
  }
  for name, attrs in pairs(groups) do
    vim.api.nvim_set_hl(0, name, attrs)
  end
  sung_line, far_line = groups.YggMusicLyric, groups.YggMusicLyricFar
end

--- Tells whether lyrics are shown, the choice made with l winning over vim.g.yggdrasil_lyrics.
---@return boolean
function M.lyrics_shown()
  return showing_lyrics()
end

--- Tells whether the panel is on screen.
---@return boolean
function M.is_open()
  if current == nil or not vim.api.nvim_win_is_valid(current.win) then
    return false
  end
  -- another screen opened inside the panel's window leaves the window but takes its buffer
  return vim.api.nvim_buf_is_valid(current.buf)
    and vim.api.nvim_win_get_buf(current.win) == current.buf
end

--- Closes the panel, its cover and its animations.
---@param keep_window? boolean leave the window open, it shows something else now
function M.close(keep_window)
  if not current then
    return
  end
  local closing = current
  current = nil
  if closing.timer then
    closing.timer:stop()
    closing.timer:close()
  end
  if closing.equalizer then
    closing.equalizer:stop()
  end
  require("yggdrasil.hud.portrait").close("music")
  if not keep_window then
    pcall(vim.api.nvim_win_close, closing.win, true)
  end
end

local function view()
  return {
    lyrics = current.lyrics,
    translation = translated and current.translation or nil,
    favorite = current.favorite,
    library = current.library,
    focus = current.focus,
    sweep = current.sweep,
    elapsed = current.elapsed,
    eq_ms = current.eq_ms,
    eq_style = style,
    playing = current.track.playing,
    style = current.style,
    words = current.words,
    hide_lyrics = not current.visible_lyrics,
  }
end

local function write_lines(first, last, lines)
  local buf = current.buf
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, first, last, false, lines)
  vim.bo[buf].modifiable = false
end

local function paint(piece, marks, offset)
  local namespace = namespaces[piece]
  vim.api.nvim_buf_clear_namespace(current.buf, namespace, 0, -1)
  for _, mark in ipairs(marks) do
    local row = offset + mark.row
    vim.api.nvim_buf_set_extmark(current.buf, namespace, row, mark.col, {
      end_row = row,
      end_col = mark.end_col,
      hl_group = mark.group,
    })
  end
end

-- what a piece looks like, so a tick that changed nothing repaints nothing
local function signature(built)
  local parts = { table.concat(built.lines, "\n") }
  for _, mark in ipairs(built.marks) do
    table.insert(parts, ("%d:%d:%d:%s"):format(mark.row, mark.col, mark.end_col, mark.group))
  end
  return table.concat(parts, "|")
end

local function draw_piece(piece, row, built)
  local drawn = signature(built)
  if current.drawn[piece] == drawn then
    return
  end
  current.drawn[piece] = drawn
  write_lines(row, row + #built.lines, built.lines)
  paint(piece, built.marks, row)
end

local function draw_lyrics()
  if not current.visible_lyrics then
    return
  end
  draw_piece("lyrics", layout.ROWS.lyrics, layout.lyrics_block(view()))
end

local function draw_equalizer()
  if type(current.lyrics) == "table" and current.lyrics.kind == "instrumental" then
    draw_lyrics()
  end
  draw_piece(
    "equalizer",
    layout.ROWS.equalizer,
    layout.equalizer_rows(current.track, current.eq_ms, style)
  )
end

local function draw_progress()
  draw_piece(
    "progress",
    layout.ROWS.progress,
    layout.progress_row(current.elapsed, current.track.duration, current.style.bar)
  )
end

local function light_up_sung_line()
  vim.api.nvim_set_hl(0, "YggMusicLyric", far_line)
  require("yggdrasil.motion").fade_hl("YggMusicLyric", sung_line, { duration = 280 })
end

local function follow_lyrics()
  local found = current.lyrics
  if not current.visible_lyrics or not current.elapsed then
    return
  end
  if type(found) ~= "table" or found.kind ~= "synced" then
    return
  end
  local at = current.elapsed + lyric_actions.LEAD_SECONDS + studio.offset(current.track)
  local focus = lyric_actions.line_at(found.lines, at)
  local moved = focus ~= current.focus
  current.focus = focus
  current.sweep = lyric_actions.sung(found.lines, focus, at, current.track.duration)
  draw_lyrics()
  if moved then
    light_up_sung_line()
  end
end

local function follow()
  if not M.is_open() then
    return
  end
  current.elapsed = require("yggdrasil.music").elapsed()
  draw_progress()
  follow_lyrics()
end

-- forgets the last song's lyrics, telling whether the song changed
local function reset_lyrics(track)
  local name = lyric_actions.name(track)
  if current.lyrics_for == name then
    return false
  end
  current.lyrics_for, current.lyrics, current.focus, current.sweep = name, nil, 0, 0
  current.translation = nil
  return true
end

-- the translation lands under the sung line whenever Claude answers, never before
local function translate(track, found)
  if not translated or not current.visible_lyrics then
    return
  end
  local shown, name = current, current.lyrics_for
  local key = require("yggdrasil.music.actions").track_key(track)
  if not key then
    return
  end
  translation.fetch(key, found, function(lines)
    if current ~= shown or shown.lyrics_for ~= name then
      return
    end
    shown.translation = lines
    draw_lyrics()
  end)
end

local function load_lyrics(track)
  local shown, name = current, current.lyrics_for
  shown.fetching = true
  lyrics.fetch(track, function(found)
    -- the song may have changed or the panel closed while LRCLIB answered
    if current ~= shown or shown.lyrics_for ~= name then
      return
    end
    shown.fetching = false
    shown.lyrics = found
    shown.focus = type(found) == "table" and found.kind == "plain" and 1 or 0
    draw_lyrics()
    follow()
    translate(track, found)
  end)
end

local function draw(track, source)
  local song_changed = reset_lyrics(track)
  current.elapsed = require("yggdrasil.music").elapsed()
  current.favorite, current.library = library.info(track)
  local built = layout.panel(track, view())
  write_lines(0, -1, built.lines)
  current.drawn = {}
  for _, piece in ipairs(PIECES) do
    paint(piece, built.marks[piece], 0)
  end
  if song_changed then
    require("yggdrasil.hud.portrait").close("music")
    current.fetching = false
  end
  if current.visible_lyrics and current.lyrics == nil and not current.fetching then
    load_lyrics(track)
  end

  local shown, drawn = current, current.drawn
  cover.fetch(track, source, function(file)
    -- the song may have changed or the panel closed while the cover was on its way
    if not file or current ~= shown or shown.drawn ~= drawn then
      return
    end
    require("yggdrasil.hud.portrait").show(
      shown.win,
      file,
      frame.anchor(shown.win, built.cover),
      "music"
    )
  end)
end

-- only plain lyrics scroll, synced ones follow the song on their own
local function scroll(step)
  if type(current.lyrics) ~= "table" or current.lyrics.kind ~= "plain" then
    return
  end
  current.focus = layout.clamp_scroll(current.lyrics, current.focus + step)
  draw_lyrics()
end

local function center_keys(map)
  require("yggdrasil.music.center").bind(map, M.close)
  map("a", function()
    current.pinned = false
    ambient = not ambient
    M.resize()
  end, "Ambient mode")
  map("m", function()
    current.pinned = not current.pinned
    M.resize()
    if current.pinned then
      vim.cmd("wincmd p")
    end
  end, "Pin compact player")
end

local function studio_keys(map)
  local function adjust(delta)
    if
      not current.visible_lyrics
      or type(current.lyrics) ~= "table"
      or current.lyrics.kind ~= "synced"
    then
      return vim.notify("Show synced lyrics to adjust timing")
    end
    studio.adjust(current.track, delta)
    follow()
  end
  map(",", function()
    adjust(-250)
  end, "Delay lyrics by 250 ms")
  map(".", function()
    adjust(250)
  end, "Advance lyrics by 250 ms")
  map("0", function()
    adjust(0)
  end, "Reset lyric timing")
  map("L", function()
    studio.pick(current.track, current.source, current.lyrics, false)
  end, "Search lyrics")
  map("B", function()
    studio.pick(current.track, current.source, current.lyrics, true)
  end, "Saved verses")
end

local function map_keys(buf)
  local music = require("yggdrasil.music")
  local function map(lhs, fn, desc)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, desc = desc })
  end
  center_keys(map)
  studio_keys(map)
  map("p", function()
    music.control("playpause")
  end, "Play or pause")
  map("n", function()
    music.control("next")
  end, "Next song")
  map("b", function()
    music.control("previous")
  end, "Previous song")
  map("j", function()
    scroll(1)
  end, "Scroll the lyrics down")
  map("k", function()
    scroll(-1)
  end, "Scroll the lyrics up")
  map("<Tab>", function()
    current.pinned = false
    ambient = false
    album = not album
    if album and choose() == compact then
      album = false
      return vim.notify("Album view needs more room", vim.log.levels.INFO, { title = "Music" })
    end
    M.resize()
  end, "Toggle album view")
  map("t", function()
    translated = not translated
    if translated and not current.translation and current.lyrics then
      translate(current.track, current.lyrics)
    end
    draw_lyrics()
  end, "Toggle translation")
  map("f", function()
    local shown, track, source = current, current.track, current.source
    library.toggle(track, function(added)
      if added and source and vim.g.yggdrasil_music_sync ~= false then
        require("yggdrasil.music.service").run("save", track, source)
      end
      if current == shown and M.is_open() and current.track == track then
        draw(track, current.source)
      end
    end)
  end, "Toggle favorite and save new likes")
  map("w", function()
    M.close()
    require("yggdrasil.music.recap").open(tostring(os.date("%Y")), true)
  end, "Project soundtrack")
  map("h", function()
    M.close()
    library.pick(false)
  end, "Listening history")
  map("F", function()
    M.close()
    library.pick(true)
  end, "Local favorites")
  map("v", function()
    style = ({ bars = "wave", wave = "off", off = "bars" })[style]
    draw_equalizer()
  end, "Cycle bars, wave or off")
  map("l", M.toggle_lyrics, "Show or hide the lyrics")
  map("q", function()
    M.close()
  end, "Close")
  map("<Esc>", function()
    M.close()
  end, "Close")
end

-- where the panel sits and how tall it is, it grows upward from the statusline's corner
local function placement()
  local height = layout.height(not current.visible_lyrics)
  local centered = ambient and not current.pinned
  return {
    relative = "editor",
    row = centered and math.floor((vim.o.lines - height - 2) / 2)
      or math.max(0, vim.o.lines - height - vim.o.cmdheight - 3),
    col = centered and math.floor((vim.o.columns - layout.WIDTH - 2) / 2)
      or math.max(0, vim.o.columns - layout.WIDTH - 2),
    footer = current.pinned and " m Unpin   ? Menu   q Close "
      or " ? Menu  + Save  C Duo  L Lyrics  a Glow  m Pin ",
    width = layout.WIDTH,
    height = height,
  }
end

local function open_window(buf)
  local skin = require("yggdrasil.skin")
  return vim.api.nvim_open_win(
    buf,
    true,
    vim.tbl_extend("force", placement(), {
      style = "minimal",
      border = skin.border(),
      title = skin.title(" " .. current.words.title .. " "),
      title_pos = "center",
      footer_pos = "center",
      -- the cover float sits at 45, so the panel stays under it
      zindex = 40,
    })
  )
end

local function resume()
  local shown = current
  if focused then
    shown.timer:start(
      FOLLOW_MS,
      FOLLOW_MS,
      vim.schedule_wrap(function()
        if focused and current == shown then
          follow()
        end
      end)
    )
  end
end

local function start_animations()
  current.timer = assert(vim.uv.new_timer())
  resume()
  -- the equalizer is pure decoration, so it rides the motion loop and stills with <leader>um
  local shown = current
  current.equalizer = require("yggdrasil.motion").loop({
    interval = EQ_MS,
    on_tick = function(ms)
      if current ~= shown then
        return false
      end
      if ambient and not shown.pinned and focused and shown.track.playing then
        require("yggdrasil.music.ambient").paint(shown.win, ms)
      end
      if not focused or style == "off" or not current.track or not current.track.playing then
        return
      end
      current.eq_ms = ms
      draw_equalizer()
    end,
  })
end

--- Shows the lyrics under the song or hides them, resizing the panel around the change.
function M.toggle_lyrics()
  lyrics_shown = not showing_lyrics()
  -- the statusline sings the lyrics too, so it hears about the choice
  require("yggdrasil.utils").refresh_statusline()
  M.resize()
end

function M.resize()
  if not M.is_open() then
    return
  end
  local next_layout, visible = choose()
  if not next_layout then
    return M.close()
  end
  layout, current.visible_lyrics = next_layout, visible
  if current.pinned then
    layout, current.visible_lyrics = compact, false
  end
  vim.api.nvim_win_set_config(current.win, placement())
  frame.focus(current.win)
  if ambient and not current.pinned then
    require("yggdrasil.music.ambient").paint(current.win, 0)
  else
    vim.wo[current.win].winhighlight = current.highlights
  end
  -- the panel moved, so the cover is placed anew instead of left where the panel was
  require("yggdrasil.hud.portrait").close("music")
  draw(current.track, current.source)
end

--- Redraws the panel for a new song or state, if it is open.
---@param track table|nil
---@param source string|nil
function M.update(track, source)
  if not M.is_open() then
    return
  end
  if not track then
    return M.close()
  end
  if current.lyrics_for ~= lyric_actions.name(track) then
    frame.focus(current.win)
  end
  current.track, current.source = track, source
  draw(track, source)
end

--- Opens the panel for a track, focused so its keys work right away.
---@param track table
---@param source string|nil "cider" or "music"
function M.open(track, source)
  if M.is_open() then
    return vim.api.nvim_set_current_win(current.win)
  end
  local next_layout, visible = choose()
  if not next_layout then
    return
  end
  local lore = require("yggdrasil.franchise").current()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  current = {
    buf = buf,
    track = track,
    source = source,
    eq_ms = 0,
    drawn = {},
    style = lore.skin.music,
    words = lore.music,
  }
  layout, current.visible_lyrics = next_layout, visible
  local shown = current
  current.win = open_window(buf)
  vim.wo[current.win].wrap = false
  vim.wo[current.win].scrolloff = 0
  frame.focus(current.win)
  current.highlights = vim.wo[current.win].winhighlight
  if ambient then
    require("yggdrasil.music.ambient").paint(current.win, 0)
  end
  map_keys(buf)
  vim.api.nvim_create_autocmd("WinLeave", {
    buffer = buf,
    callback = function()
      if current == shown and not shown.pinned then
        M.close()
      end
    end,
  })
  -- something else loaded in the panel's window wipes its buffer without leaving the window
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      vim.schedule(function()
        if current == shown then
          M.close(true)
        end
      end)
    end,
  })
  draw(track, source)
  start_animations()
end

function M.setup()
  define_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_music_panel", { clear = true })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = M.resize })
  vim.api.nvim_create_autocmd({ "FocusLost", "FocusGained" }, {
    group = group,
    callback = function(ev)
      focused = ev.event == "FocusGained"
      if M.is_open() then
        if focused then
          resume()
        else
          current.timer:stop()
        end
      end
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = define_highlights,
  })
end

return M
