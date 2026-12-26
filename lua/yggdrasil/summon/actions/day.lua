-- Claude's day, kept across sessions and editors in yggdrasil_claude_day.json: the turns that
-- ended today, the ones that failed, what each session has cost and the last turns with their
-- time, so waking from a rest can tell what Claude finished meanwhile. Pure logic only.
local M = {}

-- the turns kept with their time, enough for any rest
M.KEPT_ENDS = 30

--- A day nobody has worked yet.
---@param date string like "2026-12-18"
---@return table
function M.empty(date)
  return { date = date, turns = 0, failed = 0, costs = {}, base = {}, ends = {} }
end

-- a session resumed after longer than this counts from zero again
M.KEPT_BASE_DAYS = 14

-- the date some days before another, both like "2026-12-18"
local function days_before(date, days)
  local year, month, day = date:match("^(%d+)-(%d+)-(%d+)$")
  if not year then
    return ""
  end
  return tostring(os.date(
    "%Y-%m-%d",
    -- noon, so a clock change never lands on the day beside it
    os.time({
      year = tonumber(year) or 0,
      month = tonumber(month) or 1,
      day = (tonumber(day) or 1) - days,
      hour = 12,
    })
  ))
end

-- what every session had cost when a new day starts, from the day before it
local function carried(day, date)
  local base = {}
  local oldest = days_before(date, M.KEPT_BASE_DAYS)
  for session, kept in pairs(type(day.base) == "table" and day.base or {}) do
    if type(kept) == "table" and tostring(kept.date) >= oldest then
      base[session] = kept
    end
  end
  for session, cost in pairs(type(day.costs) == "table" and day.costs or {}) do
    base[session] = { cost = tonumber(cost) or 0, date = day.date }
  end
  return base
end

-- the stored day when it is today's, a fresh one otherwise
local function today_of(day, date)
  if type(day) ~= "table" then
    return M.empty(date)
  end
  if day.date ~= date then
    local fresh = M.empty(date)
    fresh.base = carried(day, date)
    return fresh
  end
  local copy = vim.deepcopy(day)
  copy.costs = type(copy.costs) == "table" and copy.costs or {}
  copy.base = type(copy.base) == "table" and copy.base or {}
  copy.ends = type(copy.ends) == "table" and copy.ends or {}
  copy.turns = tonumber(copy.turns) or 0
  copy.failed = tonumber(copy.failed) or 0
  return copy
end

--- Counts a turn that just ended.
---@param day table|nil the stored day
---@param date string today
---@param ended { at: integer, failed: boolean, files: integer } at in epoch seconds
---@return table the new day
function M.add_turn(day, date, ended)
  local next_day = today_of(day, date)
  next_day.turns = next_day.turns + 1
  if ended.failed then
    next_day.failed = next_day.failed + 1
  end
  next_day.last_at = ended.at
  table.insert(next_day.ends, { at = ended.at, failed = ended.failed, files = ended.files })
  while #next_day.ends > M.KEPT_ENDS do
    table.remove(next_day.ends, 1)
  end
  return next_day
end

--- Follows what a session has cost across midnight: the last cost seen on an earlier day is where
--- today starts from.
---@param seen { cost: number, date: string, base?: number }|nil
---@param date string today
---@param cost? number what it reports now, the last one seen when nil
---@return { cost: number, date: string, base?: number }
function M.see_cost(seen, date, cost)
  if not seen then
    return { cost = cost or 0, date = date }
  end
  local base = seen.base
  if seen.date ~= date then
    base = seen.cost
  end
  -- under its old cost it was started over, and its count with it
  if base and cost and cost < base then
    base = nil
  end
  return { cost = cost or seen.cost, date = date, base = base }
end

--- Keeps what a session has cost so far. A session's cost only grows, so the highest one wins, and
--- what it had already cost before today never counts as today's.
---@param day table|nil the stored day
---@param date string today
---@param session string|nil
---@param cost number|nil dollars, from Claude Code's statusline
---@param base? number what it had cost when the day started, when this editor saw it
---@return table the new day
function M.add_cost(day, date, session, cost, base)
  local next_day = today_of(day, date)
  if not session or type(cost) ~= "number" then
    return next_day
  end
  local known = next_day.base[session]
  if base and base > (known and known.cost or 0) then
    known = { cost = base, date = date }
  end
  -- a session that starts the day under its old cost was started over, so its count did too
  if known and next_day.costs[session] == nil and cost < known.cost then
    known = nil
  end
  next_day.base[session] = known
  next_day.costs[session] = math.max(tonumber(next_day.costs[session]) or 0, cost)
  return next_day
end

--- What every session has cost today together.
---@param day table|nil
---@return number dollars
function M.total_cost(day)
  local total = 0
  local base = type(day) == "table" and type(day.base) == "table" and day.base or {}
  for session, cost in pairs(type(day) == "table" and day.costs or {}) do
    local before = type(base[session]) == "table" and tonumber(base[session].cost) or 0
    total = total + math.max(0, (tonumber(cost) or 0) - before)
  end
  return total
end

--- What Claude finished since a moment, nil when no turn ended since then.
---@param day table|nil the stored day
---@param since integer epoch seconds
---@return { turns: integer, failed: integer, files: integer }|nil
function M.away(day, since)
  local tally = { turns = 0, failed = 0, files = 0 }
  for _, ended in ipairs(type(day) == "table" and day.ends or {}) do
    if ended.at >= since then
      tally.turns = tally.turns + 1
      tally.failed = tally.failed + (ended.failed and 1 or 0)
      tally.files = tally.files + (tonumber(ended.files) or 0)
    end
  end
  return tally.turns > 0 and tally or nil
end

local function counted(count, one, many)
  if count == 0 then
    return "no " .. many
  end
  return count == 1 and ("one " .. one) or ("%d %s"):format(count, many)
end

--- The moment the character says on waking about what Claude did meanwhile: a failure when
--- every turn failed, what got done otherwise, nothing when nothing ended.
---@param away table|nil from M.away
---@return { moment: string, vars: table }|nil
function M.recap(away)
  if not away then
    return nil
  end
  if away.failed == away.turns then
    return { moment = "claude_failed", vars = {} }
  end
  return {
    moment = "claude_while_away",
    vars = {
      turns = counted(away.turns, "task", "tasks"),
      files = counted(away.files, "file", "files"),
    },
  }
end

--- Dollars as the panel writes them.
---@param usd number
---@return string
function M.dollars(usd)
  return ("$%.2f"):format(usd)
end

--- The HUD's line about Claude today, nil when the day has no turn yet.
---@param day table|nil the stored day
---@param date string today
---@return { turns: integer, failed: integer, cost: number, last_at: integer|nil }|nil
function M.today(day, date)
  if type(day) ~= "table" or day.date ~= date or (tonumber(day.turns) or 0) == 0 then
    return nil
  end
  return {
    turns = tonumber(day.turns) or 0,
    failed = tonumber(day.failed) or 0,
    cost = M.total_cost(day),
    last_at = day.last_at,
  }
end

return M
