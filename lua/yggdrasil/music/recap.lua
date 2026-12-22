-- Monthly counts by project. Never store a branch, commit message or project path.
local M = {}
local path = vim.fn.stdpath("state") .. "/yggdrasil_wrapped.json"
local function project(root)
  return vim.fn.sha256(vim.fs.normalize(root or require("yggdrasil.git").repo()))
end
function M.add(data, month, id, kind, track)
  data[month] = data[month] or {}
  local row = data[month][id] or { songs = {} }
  data[month][id] = row
  row[kind] = (row[kind] or 0) + 1
  if track and track.playing then
    local key = assert(require("yggdrasil.music.actions").track_key(track))
    local song = row.songs[key]
      or { label = (track.artist .. " · " .. track.title):gsub("[\r\n]", " ") }
    row.songs[key] = song
    song[kind] = (song[kind] or 0) + 1
  end
  return data
end

function M.record(kind, root, track)
  if vim.g.yggdrasil_music == false then
    return
  end
  local month, id = tostring(os.date("%Y-%m")), project(root)
  require("yggdrasil.state").update(path, function(data)
    return M.add(data, month, id, kind, track)
  end)
end

local fields = { "plays", "commits", "prs", "passed", "failed" }
local function merge(dest, row)
  for _, key in ipairs(fields) do
    dest[key] = (dest[key] or 0) + (row[key] or 0)
  end
end
function M.summary(data, period, id)
  local totals = {}
  ---@type table<string,table>
  local songs = {}
  for month, projects in pairs(data) do
    if vim.startswith(month, period) then
      for root, row in pairs(projects) do
        if not id or id == root then
          merge(totals, row)
          for key, song in pairs(row.songs) do
            songs[key] = songs[key] or { label = song.label }
            merge(songs[key], song)
          end
        end
      end
    end
  end
  local list = vim.tbl_values(songs)
  table.sort(list, function(a, b)
    if a.plays ~= b.plays then
      return a.plays > b.plays
    end
    if a.commits ~= b.commits then
      return a.commits > b.commits
    end
    return a.label < b.label
  end)
  return totals, list
end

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
  local root = require("yggdrasil.git").repo()
  local totals, songs = M.summary(
    require("yggdrasil.utils").read_json_state(path) or {},
    period,
    local_only and project(root) or nil
  )
  local lines = {
    ("  %d plays    %d commits    %d PR updates    %d trials won / %d lost"):format(
      totals.plays or 0,
      totals.commits or 0,
      totals.prs or 0,
      totals.passed or 0,
      totals.failed or 0
    ),
    "",
    "  PLAY  COMMIT  PR  PASS  FAIL    SOUNDTRACK",
  }
  for _, song in ipairs(songs) do
    table.insert(
      lines,
      ("  %4d  %6d  %2d  %4d  %4d    %s"):format(
        song.plays,
        song.commits,
        song.prs,
        song.passed,
        song.failed,
        song.label
      )
    )
  end
  if #songs == 0 then
    lines[4] = "  No music recorded in this period."
  end
  local win = require("yggdrasil.ui.panel").open({
    title = "Wrapped · "
      .. period
      .. " · "
      .. (local_only and vim.fs.basename(root) or "all projects"),
    lines = lines,
    width = 104,
    footer = "Enter copy track   y copy playlist   q close",
    keys = {
      ["<CR>"] = function(row)
        if songs[row - 3] then
          vim.fn.setreg('"', songs[row - 3].label)
        end
      end,
      y = function()
        if #songs > 0 then
          vim.fn.setreg(
            '"',
            vim.tbl_map(function(song)
              return song.label
            end, songs)
          )
        end
      end,
    },
  })
  vim.api.nvim_win_set_cursor(win, { 4, 0 })
end
function M.setup()
  local group = vim.api.nvim_create_augroup("YggRecap", { clear = true })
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
