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
  return { date = date, turns = 0, failed = 0, costs = {}, ends = {} }
end

-- the stored day when it is today's, a fresh one otherwise
local function today_of(day, date)
  if type(day) ~= "table" or day.date ~= date then
    return M.empty(date)
  end
  local copy = vim.deepcopy(day)
  copy.costs = type(copy.costs) == "table" and copy.costs or {}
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

--- Keeps what a session has cost so far. A session's cost only grows, so the highest one wins.
---@param day table|nil the stored day
---@param date string today
---@param session string|nil
---@param cost number|nil dollars, from Claude Code's statusline
---@return table the new day
function M.add_cost(day, date, session, cost)
  local next_day = today_of(day, date)
  if not session or type(cost) ~= "number" then
    return next_day
  end
  next_day.costs[session] = math.max(tonumber(next_day.costs[session]) or 0, cost)
  return next_day
end

--- What every session of the day has cost together.
---@param day table|nil
---@return number dollars
function M.total_cost(day)
  local total = 0
  for _, cost in pairs(type(day) == "table" and day.costs or {}) do
    total = total + (tonumber(cost) or 0)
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
