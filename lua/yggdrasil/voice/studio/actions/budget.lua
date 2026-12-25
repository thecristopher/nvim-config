-- Pure money logic of the voice studio: what the paid model may spend today, when it falls back to
-- the free one, and the ledger that remembers it between sessions.
local M = {}

M.PAID = "drama-3"
M.FREE = "s2.1-pro-free"

-- dollars per million bytes of text, a little over what Drama 3 charged in testing so the ledger
-- never thinks it spent less than it did
M.PRICE_PER_MILLION = 15

M.DEFAULTS = {
  -- what the paid model may spend in a day before the free one takes over
  daily = 0.10,
  monthly = 2,
  -- the prepaid balance the paid model never digs below
  floor = 0.5,
  -- times a day the studio asks the writer for fresh takes for one role
  writes = 3,
}

---What a take costs on the paid model.
---@param bytes integer length of the text sent
---@return number dollars
function M.cost(bytes)
  return bytes * M.PRICE_PER_MILLION / 1e6
end

---The ledger for today: the day's spend and writes start over on a new day, everything else stays.
---@param ledger table|nil as read from state
---@param today string as YYYY-MM-DD
---@return table
function M.rollover(ledger, today)
  local fresh = vim.deepcopy(ledger or {})
  fresh.mode = fresh.mode or "local"
  if fresh.day ~= today then
    fresh.day, fresh.spent, fresh.writes = today, 0, 0
  end
  local month = today:sub(1, 7)
  if fresh.month ~= month then
    fresh.month, fresh.month_spent = month, 0
  end
  return fresh
end

---Whether the paid model may voice a take today, and why not when it may not.
---@param ledger table rolled over to today
---@param bytes integer length of the take
---@param limits { daily: number, monthly?: number, floor: number }
---@return boolean allowed
---@return string|nil reason
function M.paid_allowed(ledger, bytes, limits)
  if ledger.broke == ledger.day then
    return false, "out of credit"
  end
  local cost = M.cost(bytes)
  if (ledger.spent or 0) + cost > limits.daily then
    return false, "daily cap reached"
  end
  if limits.monthly and (ledger.month_spent or 0) + cost > limits.monthly then
    return false, "monthly cap reached"
  end
  if ledger.balance and ledger.balance - cost < limits.floor then
    return false, "balance at the floor"
  end
  return true, nil
end

---The model that voices a take: the paid one while the budget allows, the free one otherwise.
---@param ledger table rolled over to today
---@param bytes integer
---@param limits { daily: number, monthly?: number, floor: number }
---@return string
function M.model(ledger, bytes, limits)
  return M.paid_allowed(ledger, bytes, limits) and M.PAID or M.FREE
end

---Writes a paid take into the ledger, the balance going down with it until the wallet is read again.
---@param ledger table rolled over to today
---@param bytes integer
---@return table
function M.spend(ledger, bytes)
  local next = vim.deepcopy(ledger)
  local cost = M.cost(bytes)
  next.spent = (next.spent or 0) + cost
  next.month_spent = (next.month_spent or 0) + cost
  next.balance = next.balance and next.balance - cost or nil
  return next
end

---Whether the studio may ask Claude for fresh takes once more today.
---@param ledger table rolled over to today
---@param limits { writes: integer }
---@return boolean
function M.writer_due(ledger, limits)
  return (ledger.writes or 0) < limits.writes
end

---The week a day falls in, named by its Monday, so the week's tallies start over every Monday.
---@param date { year: integer, month: integer, day: integer, wday: integer } like os.date("*t")
---@return string YYYY-MM-DD of that week's Monday
function M.week_of(date)
  local since_monday = (date.wday + 5) % 7
  local monday =
    os.time({ year = date.year, month = date.month, day = date.day - since_monday, hour = 12 })
  return tostring(os.date("%Y-%m-%d", monday))
end

-- what the week counts: takes played from the cache, takes voiced while the moment waited, and
-- every take Fish Audio voiced by model
M.TALLIES = { "from_cache", "voiced_live", "drama", "free" }

---Counts one more of a tally this week, every tally starting over on a new week.
---@param ledger table
---@param name string one of M.TALLIES
---@param week string as week_of gives it
---@return table
function M.tally(ledger, name, week)
  local next = vim.deepcopy(ledger)
  local stats = next.stats or {}
  if stats.week ~= week then
    stats = { week = week }
  end
  stats[name] = (stats[name] or 0) + 1
  next.stats = stats
  return next
end

---This week's tallies, zero for any nothing counted yet.
---@param ledger table
---@param week string as week_of gives it
---@return { from_cache: integer, voiced_live: integer, drama: integer, free: integer }
function M.week_stats(ledger, week)
  local stats = ledger.stats and ledger.stats.week == week and ledger.stats or {}
  local counts = {}
  for _, name in ipairs(M.TALLIES) do
    counts[name] = stats[name] or 0
  end
  return counts
end

---The share of the week's takes that played straight from the cache, nil before any played.
---@param stats { from_cache: integer, voiced_live: integer }
---@return integer|nil percent
function M.hit_rate(stats)
  local played = stats.from_cache + stats.voiced_live
  if played == 0 then
    return nil
  end
  return math.floor(stats.from_cache * 100 / played + 0.5)
end

---What the paid model may still spend today, never below zero.
---@param ledger table rolled over to today
---@param limits { daily: number, monthly?: number }
---@return number dollars
function M.left_today(ledger, limits)
  local day = limits.daily - (ledger.spent or 0)
  local month = (limits.monthly or math.huge) - (ledger.month_spent or 0)
  return math.max(0, math.min(day, month))
end

---The studio's line on the HUD: the paid budget left today and the week's cache hits.
---@param left number dollars left today
---@param rate integer|nil percent played from the cache this week
---@return string
function M.hub_desc(left, rate)
  local week = rate and ("%d%% played from the cache this week"):format(rate)
    or "nothing played this week yet"
  return ("$%.2f of Drama 3 left today, %s."):format(left, week)
end

---The limits in use: the defaults, with any the config sets over them.
---@param overrides { daily?: number, monthly?: number, floor?: number, writes?: integer }|nil
---@return { daily: number, monthly?: number, floor: number, writes: integer }
function M.limits(overrides)
  return vim.tbl_extend("force", M.DEFAULTS, overrides or {})
end

return M
