-- Monthly listening and development counts share the original project and song keys.
local M = {}
local fields = { "plays", "commits", "prs", "passed", "failed", "ms", "night", "sessions" }

local function merge(dest, row)
  for _, field in ipairs(fields) do
    dest[field] = (dest[field] or 0) + (row[field] or 0)
  end
  dest.longest = math.max(dest.longest or 0, row.longest or 0)
end

local function heard(song)
  return (song.plays or 0) > 0 or (song.ms or 0) > 0
end

local function collect(row, month, include, totals, songs, first)
  if include then
    merge(totals, row)
  end
  for key, song in pairs(row.songs) do
    if heard(song) and (not first[key] or month < first[key]) then
      first[key] = month
    end
    if include then
      songs[key] = songs[key] or { label = song.label }
      songs[key].artist = song.artist or songs[key].artist
      merge(songs[key], song)
    end
  end
end

local function describe(totals, songs, first, period)
  local artists = {}
  totals.discoveries = 0
  for key, song in pairs(songs) do
    local artist = song.artist or song.label:match("^(.-) · ")
    if artist and artist ~= "" then
      artists[vim.fn.tolower(artist)] = true
    end
    if first[key] and vim.startswith(first[key], period) then
      totals.discoveries = totals.discoveries + 1
    end
  end
  totals.artists = vim.tbl_count(artists)
end

--- Rank tracks by a metric with stable ordering for ties.
---@param songs table[]
---@param metric string
function M.rank(songs, metric)
  table.sort(songs, function(a, b)
    if a[metric] ~= b[metric] then
      return a[metric] > b[metric]
    end
    if a.plays ~= b.plays then
      return a.plays > b.plays
    end
    if a.commits ~= b.commits then
      return a.commits > b.commits
    end
    return a.label < b.label
  end)
end

--- Aggregate a month or year and find first appearances within the same project scope.
---@param data table
---@param period string
---@param id? string
---@return table,table[]
function M.summary(data, period, id)
  local totals, songs, first = {}, {}, {}
  merge(totals, {})
  for month, projects in pairs(data) do
    for root, row in pairs(projects) do
      if not id or root == id then
        collect(row, month, vim.startswith(month, period), totals, songs, first)
      end
    end
  end
  describe(totals, songs, first, period)
  local list = vim.tbl_values(songs)
  M.rank(list, "plays")
  return totals, list
end
return M
