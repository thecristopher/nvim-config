local playlist = require("yggdrasil.music.playlist")
local actions = require("yggdrasil.music.actions.companion")
local music_actions = require("yggdrasil.music.actions")
local M = {}
local path = vim.fn.stdpath("state") .. "/yggdrasil_companion_music.json"
local failures = {}
local last, remarked
local focused = true

local function role()
  local franchise = require("yggdrasil.franchise")
  local region = require("yggdrasil.themes").current()
  local words = (franchise.current().listening or {})[region.name]
  if not words then
    return
  end
  local stage, level = require("yggdrasil.approval").progress(region)
  return {
    name = region.character,
    key = franchise.name() .. "/" .. region.name,
    words = words,
    stage = stage,
    unlocked = (level or 0) >= 1,
  }
end

local function read(key)
  local all = require("yggdrasil.utils").read_json_state(path) or {}
  return all[key] or { songs = {} }
end

local function update(key, change, done, failed)
  require("yggdrasil.state").update(path, function(all)
    local list = all[key] or { songs = {} }
    if not change(list) then
      return nil, false
    end
    all[key] = list
    return all, true
  end, function(ok, changed)
    if not ok then
      if failed then
        failed()
      end
      return vim.notify("Could not save companion music", vim.log.levels.WARN)
    end
    if changed and done then
      done()
    end
  end)
end

local sync, busy = playlist.new(path, read, update)

local function automatic()
  return vim.g.yggdrasil_companion_sync ~= false and vim.g.yggdrasil_music ~= false
end

local function edit(key, action, track, done)
  local active = role()
  if not active or active.key ~= key or not track then
    return
  end
  if action == "share" and not active.unlocked then
    return vim.notify("Unlock the first permanent memory in :Approval")
  end
  update(key, function(list)
    if not actions.edit(list, action, track, active.unlocked) then
      return false
    end
    playlist.visibility(list, action, track)
    if action ~= "remove" and automatic() then
      list.sync = list.sync or {}
      list.sync.revision = (list.sync.revision or 0) + 1
      list.sync.pending = true
    end
    return true
  end, function()
    if action ~= "remove" and automatic() then
      sync(key, false, false)
    end
    done()
  end)
end

local function remember(event, root)
  if vim.g.yggdrasil_music == false or not vim.uv.fs_stat(path) then
    return
  end
  local active = role()
  if not active then
    return
  end
  local track = require("yggdrasil.music").now_playing()
  local id = actions.key(track)
  local repo = active.key .. "/" .. vim.fn.sha256(root)
  local recovered = failures[repo] ~= nil and failures[repo] == id
  if event == "failed" or event == "passed" then
    failures[repo] = event == "failed" and track and track.playing and id or nil
  end
  if not track or not track.playing or not read(active.key).songs[id] then
    return
  end
  local date = tostring(os.date("%Y-%m-%d"))
  update(active.key, function(list)
    return actions.remember(list, track, event, date, recovered)
  end, function()
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMusicMemory", modeline = false })
  end)
end

local previous
local function reconnect()
  local _, source = require("yggdrasil.music").now_playing()
  if source == previous then
    return
  end
  previous = source
  if not source or not automatic() then
    return
  end
  local all = require("yggdrasil.utils").read_json_state(path) or {}
  for key, list in pairs(all) do
    if list.sync and list.sync.pending and not busy(key) then
      sync(key, false, false)
    end
  end
end

local function notice()
  reconnect()
  if vim.g.yggdrasil_music_reactions ~= true or vim.g.yggdrasil_voice == false then
    return
  end
  local track = require("yggdrasil.music").now_playing()
  if not track or not track.playing then
    return
  end
  local prior, id, now = last, actions.key(track), vim.uv.now()
  last = id
  if not music_actions.remarks(remarked, now, prior, id, focused) then
    return
  end
  if
    require("yggdrasil.music.panel").is_open() or vim.api.nvim_win_get_config(0).relative ~= ""
  then
    return
  end
  local active = role()
  if not active then
    return
  end
  local list = read(active.key)
  if not list.songs[id] then
    return
  end
  local line, face = actions.reaction(active, list, track)
  if require("yggdrasil.voice.dialogue").aside(active.name, line, face) then
    remarked = now
  end
end

--- Show the current companion's playlist even if playback is stopped.
function M.open()
  if vim.g.yggdrasil_music == false then
    return vim.notify("Music is disabled")
  end
  local active = role()
  if not active then
    return vim.notify("This region has no companion playlist")
  end
  require("yggdrasil.music.companion_panel").open(active, read, edit, sync, busy)
end

--- Attach optional asides and local playlist memories to existing editor events.
function M.setup()
  vim.api.nvim_create_user_command(
    "CompanionMusic",
    M.open,
    { desc = "Open the active companion's playlist" }
  )
  local group = vim.api.nvim_create_augroup("YggCompanionMusic", { clear = true })
  local events = {
    YggdrasilTrialFailed = "failed",
    YggdrasilTrialPassed = "passed",
    YggdrasilCommitted = "commits",
    YggdrasilPublished = "prs",
  }
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = vim.tbl_keys(events),
    callback = function(ev)
      if ev.data and ev.data.root then
        remember(events[ev.match], ev.data.root)
      end
    end,
  })
  vim.api.nvim_create_autocmd(
    "User",
    { group = group, pattern = "YggdrasilMusicChanged", callback = notice }
  )
  vim.api.nvim_create_autocmd({ "FocusGained", "FocusLost" }, {
    group = group,
    callback = function(ev)
      focused = ev.event == "FocusGained"
      last = nil
    end,
  })
end
return M
