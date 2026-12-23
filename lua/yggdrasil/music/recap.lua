-- Monthly counts by project. Never store a branch, commit message or project path.
local M = {}
local stats = require("yggdrasil.music.actions.recap")
local clock
local path = vim.fn.stdpath("state") .. "/yggdrasil_wrapped.json"
local function project(root)
  return vim.fn.sha256(vim.fs.normalize(root or require("yggdrasil.git").repo()))
end
--- Apply one activity or a batch of measured listening time.
---@param data table
---@param month string
---@param id string
---@param kind string
---@param track? table
---@param batch? table
---@return table
function M.add(data, month, id, kind, track, batch)
  data[month] = data[month] or {}
  local row = data[month][id] or { songs = {} }
  data[month][id] = row
  local amount = batch and batch.ms or 1
  row[kind] = (row[kind] or 0) + amount
  if batch then
    row.sessions = (row.sessions or 0) + batch.sessions
    row.longest = math.max(row.longest or 0, batch.longest)
    row.night = (row.night or 0) + batch.night
  end
  if track and track.playing then
    local key = assert(require("yggdrasil.music.actions").track_key(track))
    local song = row.songs[key]
      or { label = (track.artist .. " · " .. track.title):gsub("[\r\n]", " ") }
    row.songs[key] = song
    song.artist = track.artist
    song[kind] = (song[kind] or 0) + amount
    if batch then
      song.night = (song.night or 0) + batch.night
    end
  end
  return data
end

--- Record a play or a development event in its local month.
---@param kind string
---@param root? string
---@param track? table
function M.record(kind, root, track)
  if vim.g.yggdrasil_music == false then
    return
  end
  local month, id = tostring(os.date("%Y-%m")), project(root)
  require("yggdrasil.state").update(path, function(data)
    return M.add(data, month, id, kind, track)
  end)
end

M.summary = stats.summary

local function write_batch(batch)
  require("yggdrasil.state").update(path, function(data)
    return M.add(data, batch.month, batch.id, "ms", batch.track, batch)
  end)
end

--- Sample playback while Neovim is in focus.
---@param track? table
---@param source? string
function M.observe(track, source)
  if not track or not track.playing then
    return clock.observe(nil)
  end
  local now = os.time()
  clock.observe({
    at = vim.uv.now(),
    month = tostring(os.date("%Y-%m", now)),
    hour = tonumber(os.date("%H", now)),
    id = project(),
    track = track,
    source = source,
    key = require("yggdrasil.music.actions").track_key(track),
  })
end

--- Open a listening recap for all projects or just the active repository.
---@param period string
---@param local_only boolean
function M.open(period, local_only)
  if
    not (
      period:match("^%d%d%d%d$")
      or period:match("^%d%d%d%d%-%d%d$")
        and tonumber(period:sub(6)) >= 1
        and tonumber(period:sub(6)) <= 12
    )
  then
    return vim.notify("Use YYYY or YYYY-MM", vim.log.levels.WARN, { title = "Music" })
  end
  if clock then
    clock.flush()
  end
  local root = require("yggdrasil.git").repo()
  local totals, songs = M.summary(
    require("yggdrasil.utils").read_json_state(path) or {},
    period,
    local_only and project(root) or nil
  )
  require("yggdrasil.music.report").open(
    period,
    local_only and vim.fs.basename(root) or "all projects",
    totals,
    songs
  )
end

--- Connect listening samples and project events to the recap.
function M.setup()
  clock = require("yggdrasil.music.actions.listening").new(write_batch)
  local group = vim.api.nvim_create_augroup("YggRecap", { clear = true })
  vim.api.nvim_create_autocmd({ "FocusLost", "VimLeavePre" }, {
    group = group,
    callback = function()
      clock.observe(nil)
    end,
  })
  local kinds = {
    YggdrasilCommitted = "commits",
    YggdrasilPublished = "prs",
    YggdrasilTrialPassed = "passed",
    YggdrasilTrialFailed = "failed",
  }
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = vim.tbl_keys(kinds),
    callback = function(ev)
      if ev.data and ev.data.root then
        M.record(kinds[ev.match], ev.data.root, require("yggdrasil.music").now_playing())
      end
    end,
  })
  vim.api.nvim_create_user_command("YggWrapped", function(cmd)
    M.open(cmd.args ~= "" and cmd.args or tostring(os.date("%Y")), cmd.bang)
  end, { bang = true, nargs = "?", desc = "Music and development recap (! current project)" })
end
return M
