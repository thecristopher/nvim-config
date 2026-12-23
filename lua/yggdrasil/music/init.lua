-- The soundtrack of the run: shows what Cider or Apple Music plays in the statusline and drives
-- play/pause, next and previous from a panel with the album cover. Cider is asked first because it
-- runs on every OS, Apple Music after it on macOS and Windows. `vim.g.yggdrasil_music = false`
-- turns it off, `vim.g.yggdrasil_cider_token` carries Cider's API token when its auth is on.
-- A new song tints the music groups after its cover and fires
-- `User YggdrasilMusicChanged`, and while the panel is closed the statusline sings its lyrics.
local actions = require("yggdrasil.music.actions")
local panel = require("yggdrasil.music.panel")
local ticker = require("yggdrasil.music.ticker")
local tint = require("yggdrasil.music.tint")

local M = {}

local POLL_MS = 3000
local MAX_TEXT = 40
local apple = actions.apple_music(require("yggdrasil.utils").platform())

local timer
local observe
local polling = false
local now = { source = nil, track = nil, label = "", polled_at = 0 }
-- what the statusline piece returned last and how wide the sung line may be, measured from it
local shown = ""
local lyric_width = MAX_TEXT
local warned_token = false
local focused = true

local function enabled()
  return vim.g.yggdrasil_music ~= false
end

local function refresh_statusline()
  require("yggdrasil.utils").refresh_statusline()
end

local function run(cmd, on_done)
  local ok = pcall(
    vim.system,
    cmd,
    { text = true },
    vim.schedule_wrap(function(result)
      on_done(result.code == 0 and result.stdout or nil)
    end)
  )
  -- curl, osascript or powershell missing on this machine reads as a closed player
  if not ok then
    on_done(nil)
  end
end

-- the karaoke timer runs only while a song plays and someone looks at the editor
local function follow_ticker()
  if focused and now.track and now.track.playing then
    return ticker.start()
  end
  ticker.stop()
end

local counted

-- every new song heard while working counts one play toward the year card
local function count_play(key, track)
  if not key or not track or not track.playing or counted == key then
    return
  end
  counted = key
  require("yggdrasil.music.library").count(key, track)
  require("yggdrasil.music.recap").record("plays", nil, track)
end

local function show(source, track, asked_at)
  polling = false
  if not enabled() then
    source, track = nil, nil
  end
  local changed = actions.changed(now.track, now.source, track, source)
  now.source, now.track = source, track
  -- the player read its position somewhere between the question and the answer, the middle is
  -- the best guess, and the lyrics count the seconds from there until the next answer
  local answered = vim.uv.now()
  now.polled_at = asked_at and (asked_at + answered) / 2 or answered
  follow_ticker()
  if observe and focused then
    observe(track, source)
  end
  if not changed then
    return
  end
  now.label = actions.label(track, MAX_TEXT)
  count_play(actions.track_key(track), track)
  tint.follow(track, source)
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMusicChanged", modeline = false })
  refresh_statusline()
  panel.update(track, source)
end

local function ask_music()
  if not apple then
    return show(nil, nil)
  end
  local asked_at = vim.uv.now()
  run(apple.status(), function(stdout)
    local track = actions.parse_music(stdout)
    show(track and "music" or nil, track, asked_at)
  end)
end

-- a refused token looks just like a closed Cider from the statusline, so it gets said once
local function warn_refused(status)
  if warned_token or not actions.cider_refused(status) then
    return
  end
  warned_token = true
  vim.notify(
    "Cider refused the token, set vim.g.yggdrasil_cider_token or turn its auth off",
    vim.log.levels.WARN,
    { title = "Music" }
  )
end

local cider_v2 = false
local function ask_legacy()
  local token = vim.g.yggdrasil_cider_token
  run(actions.cider_command("is-playing", "GET", token), function(stdout)
    local body, status = actions.cider_answer(stdout)
    warn_refused(status)
    local playing = actions.parse_cider_playing(body)
    if playing == nil then
      return ask_music()
    end
    local asked_at = vim.uv.now()
    run(actions.cider_command("now-playing", "GET", token), function(track_stdout)
      local track = actions.parse_cider_track(actions.cider_answer(track_stdout), playing)
      if not track then
        return ask_music()
      end
      show("cider", track, asked_at)
    end)
  end)
end

local function ask_cider()
  local asked_at = vim.uv.now()
  local api = require("yggdrasil.music.actions.service")
  run(api.cider("playback", "GET"), function(stdout)
    local body, status = actions.cider_answer(stdout)
    local ok, response = pcall(vim.json.decode, body or "")
    local data = ok and type(response) == "table" and response.data
    cider_v2 = type(data) == "table" and type(data.state) == "string"
    if type(data) ~= "table" or not cider_v2 then
      if status then
        return ask_legacy()
      end
      return ask_music()
    end
    local track = api.snapshot(data)
    if not track then
      return ask_music()
    end
    show("cider", track, asked_at)
  end)
end

--- Asks the players what is playing and updates the statusline when it changed.
function M.poll()
  if polling then
    return
  end
  if not enabled() then
    return show(nil, nil)
  end
  polling = true
  ask_cider()
end

--- Sends play/pause, next or previous to whichever player answered last.
---@param control string one of actions.CONTROLS
function M.control(control)
  if not vim.tbl_contains(actions.CONTROLS, control) then
    return vim.notify("Unknown control: " .. control, vim.log.levels.WARN, { title = "Music" })
  end
  -- the players take a moment to switch tracks before they report the new one
  local function poll_soon()
    vim.defer_fn(M.poll, 400)
  end
  if now.source == "music" and apple then
    return run(apple.control(control), poll_soon)
  end

  if cider_v2 then
    local route = control == "playpause" and "toggle" or control
    return run(
      require("yggdrasil.music.actions.service").cider("playback/" .. route, "POST"),
      poll_soon
    )
  end
  run(actions.cider_command(control, "POST", vim.g.yggdrasil_cider_token), function(stdout)
    if actions.cider_answer(stdout) or not apple then
      return poll_soon()
    end
    run(apple.control(control), poll_soon)
  end)
end

--- Plays a playlist from the library in Apple Music, only on macOS where AppleScript reaches it.
---@param name string
---@return boolean started false where Apple Music cannot be asked
function M.play_playlist(name)
  if not enabled() or require("yggdrasil.utils").platform() ~= "mac" then
    return false
  end
  run(require("yggdrasil.music.actions.playlist").play_command(name), function()
    vim.defer_fn(M.poll, 400)
  end)
  return true
end

--- Pauses whichever player answered last, Apple Music when none did.
function M.pause()
  local playlist = require("yggdrasil.music.actions.playlist")
  local function poll_soon()
    vim.defer_fn(M.poll, 400)
  end
  if now.source == "cider" then
    if cider_v2 then
      return run(
        require("yggdrasil.music.actions.service").cider("playback/pause", "POST"),
        poll_soon
      )
    end
    return run(actions.cider_command("pause", "POST", vim.g.yggdrasil_cider_token), poll_soon)
  end
  if require("yggdrasil.utils").platform() == "mac" then
    run(playlist.music_pause_command(), poll_soon)
  end
end

--- Opens the now playing panel with the cover and the controls.
function M.open()
  if not panel.fits() then
    return vim.notify("The editor is too small for the music panel", vim.log.levels.INFO, {
      title = "Music",
    })
  end
  if not now.track then
    return vim.notify(
      "Nothing is playing in Cider or Apple Music",
      vim.log.levels.INFO,
      { title = "Music" }
    )
  end
  panel.open(now.track, now.source)
end

--- How many seconds into the song the player is right now, counting since the last answer.
---@return number|nil nil when nothing plays or the player did not say
function M.elapsed()
  local track = now.track
  if not track or not track.position then
    return nil
  end
  if not track.playing then
    return track.position
  end
  return track.position + (vim.uv.now() - now.polled_at) / 1000
end

--- What is playing right now, for the HUD and the tint.
---@return table|nil track nil when nothing plays
---@return string|nil source "cider" or "music"
function M.now_playing()
  return now.track, now.source
end

--- The song playing now as one HUD item, read from what the players answered last, so it never
--- waits on them. Using it opens the now playing panel.
---@return table|nil item nil when nothing plays
function M.hub_item()
  local track = now.track
  if not track then
    return nil
  end
  local line = ticker.line()
  local item =
    actions.hub_item(track, line ~= require("yggdrasil.music.actions.lyrics").NOTES and line or nil)
  item.use = M.open
  return item
end

--- The statusline piece: the line being sung while lyrics show and the panel is closed, otherwise
--- icon, artist and title, empty when nothing plays.
---@return string
function M.statusline()
  local line = ticker.line()
  shown = line and actions.lyric_label(line, lyric_width) or now.label
  return shown
end

-- the statusline as lualine rendered it last, uncut, nil before it rendered
local function bar_width()
  local ok, rendered = pcall(vim.api.nvim_get_option_value, "statusline", { win = 0 })
  if not ok or rendered == "" then
    return nil
  end
  local evaluated, info = pcall(vim.api.nvim_eval_statusline, rendered, { maxwidth = 10000 })
  return evaluated and info.width or nil
end

---Measures the room the rest of the statusline leaves, so the next sung line shows whole when it
---fits. Called before each new line is painted, from the last render.
function M.measure_lyric_room()
  local width = bar_width()
  if not width then
    return
  end
  lyric_width = actions.lyric_room(vim.o.columns, width, vim.fn.strdisplaywidth(shown), MAX_TEXT)
end

local function start()
  if not enabled() then
    return
  end
  if not timer then
    timer = assert(vim.uv.new_timer())
  end
  timer:start(0, POLL_MS, vim.schedule_wrap(M.poll))
end

local function stop()
  if timer then
    timer:stop()
  end
end

function M.apply_settings()
  if not enabled() then
    stop()
    show(nil, nil)
  elseif focused then
    start()
  end
end
function M.setup()
  local recap = require("yggdrasil.music.recap")
  recap.setup()
  observe = recap.observe
  panel.setup()
  require("yggdrasil.music.companion").setup()
  vim.api.nvim_create_user_command(
    "MusicCenter",
    require("yggdrasil.music.center").open,
    { desc = "Search and control the active music service" }
  )
  require("yggdrasil.music.soundtrack").setup()
  vim.api.nvim_create_user_command("MusicHistory", function(opts)
    require("yggdrasil.music.library").pick(opts.bang)
  end, { bang = true, desc = "Copy a title from listening history (! favorites)" })
  tint.setup()
  require("yggdrasil.music.duck").setup()
  start()
  -- nobody reads the statusline while nvim is in the background, so the players get a rest too
  local group = vim.api.nvim_create_augroup("yggdrasil_music", { clear = true })
  vim.api.nvim_create_autocmd("FocusLost", {
    group = group,
    callback = function()
      focused = false
      stop()
      follow_ticker()
    end,
  })
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      focused = true
      start()
      follow_ticker()
    end,
  })

  vim.api.nvim_create_user_command("Music", function(opts)
    M.control(opts.args ~= "" and opts.args or "playpause")
  end, {
    nargs = "?",
    complete = function()
      return actions.CONTROLS
    end,
    desc = "Play/pause, next or previous in Cider or Apple Music",
  })
end

return M
