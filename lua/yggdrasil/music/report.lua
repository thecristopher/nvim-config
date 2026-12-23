-- The interactive report and the plain text card use the same listening totals.
local stats = require("yggdrasil.music.actions.recap")
local fit = require("yggdrasil.ui.text").fit
local M = {}
local ns = vim.api.nvim_create_namespace("ygg_music_report")
local modes = { "plays", "ms", "passed", "commits", "night", "prs", "failed" }
local titles = {
  plays = "Plays",
  ms = "Time",
  passed = "Trials won",
  commits = "Commits",
  night = "Late night",
  prs = "PR updates",
  failed = "Trials lost",
}

local function duration(ms)
  if ms == 0 then
    return "n/a"
  end
  local seconds = math.floor(ms / 1000)
  if seconds < 3600 then
    return ("%dm %02ds"):format(math.floor(seconds / 60), seconds % 60)
  end
  return ("%dh %02dm"):format(math.floor(seconds / 3600), math.floor(seconds / 60) % 60)
end

local function amount(metric, value)
  if metric == "ms" or metric == "night" then
    return duration(value)
  end
  return tostring(value)
end

local function leader(songs, metric)
  local best
  for _, song in ipairs(songs) do
    if
      song[metric] > 0
      and (
        not best
        or song[metric] > best[metric]
        or (song[metric] == best[metric] and song.label < best.label)
      )
    then
      best = song
    end
  end
  if best then
    return best.label .. "  ·  " .. amount(metric, best[metric])
  end
  return "n/a"
end

--- Build a shareable text card without the repository name or paths.
---@param period string
---@param totals table
---@param songs table[]
---@return string[]
function M.card(period, totals, songs)
  return {
    "♫  Wrapped  ·  " .. period,
    ("Listening  %s  ·  Plays  %d  ·  Artists  %d"):format(
      duration(totals.ms),
      totals.plays,
      totals.artists
    ),
    ("Sessions  %d  ·  Longest  %s  ·  First heard  %d"):format(
      totals.sessions,
      duration(totals.longest),
      totals.discoveries
    ),
    "Most played   " .. leader(songs, "plays"),
    "Late night    " .. leader(songs, "night"),
    "Trials won    " .. leader(songs, "passed"),
  }
end

local function bar(value, peak)
  local count = peak > 0 and math.floor(10 * value / peak + 0.5) or 0
  if value > 0 then
    count = math.max(count, 1)
  end
  return ("━"):rep(count) .. ("·"):rep(10 - count)
end

--- Lay out a ranking and return the first selectable row.
---@param totals table
---@param songs table[]
---@param metric string
---@param width integer
---@return string[],integer
function M.lines(totals, songs, metric, width)
  local lines = {
    ("  Listening  %-10s  Sessions    %-6d  Longest      %s"):format(
      duration(totals.ms),
      totals.sessions,
      duration(totals.longest)
    ),
    ("  Plays      %-10d  Artists     %-6d  First heard  %d"):format(
      totals.plays,
      totals.artists,
      totals.discoveries
    ),
    ("  Commits    %-10d  PR updates  %-6d  Trials       %d won / %d lost"):format(
      totals.commits,
      totals.prs,
      totals.passed,
      totals.failed
    ),
    "",
    "  Late night   " .. leader(songs, "night"),
    "  Trials won   " .. leader(songs, "passed"),
    "",
    "  " .. titles[metric] .. "   ·   s change ranking",
  }
  if width < 72 then
    lines[1] = ("  Time %s   Sessions %d"):format(duration(totals.ms), totals.sessions)
    lines[2] = ("  Longest %s   Plays %d"):format(duration(totals.longest), totals.plays)
    lines[3] = ("  Artists %d   First heard %d"):format(totals.artists, totals.discoveries)
    lines[4] = ("  Commits %d   PRs %d   W %d  L %d"):format(
      totals.commits,
      totals.prs,
      totals.passed,
      totals.failed
    )
  end
  local first = #lines + 1
  local peak = songs[1] and songs[1][metric] or 0
  for i, song in ipairs(songs) do
    local graph = width >= 58 and bar(song[metric], peak) .. "  " or ""
    table.insert(
      lines,
      ("  %2d  %s%8s   %s"):format(i, graph, amount(metric, song[metric]), song.label)
    )
  end
  if #songs == 0 then
    table.insert(lines, "  No music recorded in this period.")
  end
  for i, line in ipairs(lines) do
    lines[i] = fit(line, width - 1)
  end
  return lines, first
end

local function paint(buf, lines, first)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local function highlight(row, stop, group)
    vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { end_col = stop, hl_group = group })
  end
  highlight(1, #lines[1], "YggMusicTitle")
  highlight(first - 1, #lines[first - 1], "YggMusicEqHigh")
  for row = first, #lines do
    local _, stop = lines[row]:find("^%s*%d+%s+%S+")
    if stop then
      highlight(row, stop, "YggMusicEqHigh")
    end
  end
end

--- Open the report with local sorting and clipboard actions.
---@param period string
---@param scope string
---@param totals table
---@param songs table[]
function M.open(period, scope, totals, songs)
  local mode = 1
  local width = 74
  for _, song in ipairs(songs) do
    width = math.min(100, math.max(width, 32 + vim.fn.strdisplaywidth(song.label)))
  end
  local lines, first = M.lines(totals, songs, modes[mode], math.min(width, vim.o.columns - 4))
  local win, buf
  local function redraw()
    lines, first = M.lines(totals, songs, modes[mode], vim.api.nvim_win_get_width(win))
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    paint(buf, lines, first)
  end
  local function cycle()
    mode = mode % #modes + 1
    stats.rank(songs, modes[mode])
    require("yggdrasil.music.frame").focus(win)
    redraw()
    vim.api.nvim_win_set_cursor(win, { first, 0 })
  end
  win, buf = require("yggdrasil.ui.panel").open({
    title = "Wrapped · " .. period .. " · " .. scope,
    lines = lines,
    width = width,
    stationary = true,
    footer_pos = "center",
    footer = "s sort   Enter track   y playlist   c card   q close",
    on_resize = redraw,
    keys = {
      s = cycle,
      ["<CR>"] = function(row)
        local song = songs[row - first + 1]
        if song then
          vim.fn.setreg('"', song.label)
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
      c = function()
        vim.fn.setreg('"', M.card(period, totals, songs))
        vim.notify("Wrapped card copied")
      end,
    },
  })
  paint(buf, lines, first)
  vim.api.nvim_win_set_cursor(win, { first, 0 })
end
return M
