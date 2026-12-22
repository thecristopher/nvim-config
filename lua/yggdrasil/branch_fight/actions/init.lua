-- A branch of work as a boss fight: which branches call one, when a branch is freshly created, and
-- how many steps of its road to a PR it still owes. Pure logic only.
local M = {}

-- the branch prefixes that bring a boss, one per kind of work
M.KINDS = { feature = true, bugfix = true, hotfix = true, dev = true, develop = true }

-- the road of a branch, each step one hit: its first commit, its first push and its PR
M.STEPS = { "committed", "pushed", "pr_opened" }

-- a fight on a branch nobody touched in this long was abandoned, so it leaves the state file
M.FORGET_AFTER_DAYS = 90

--- Returns the kind of work a branch starts, nil when its prefix brings no boss.
---@param branch string|nil like feature/SPLT-12-login-form
---@return string|nil kind like feature or hotfix
function M.kind(branch)
  local prefix = branch and branch:match("^(%w+)/.+")
  if prefix and M.KINDS[prefix] then
    return prefix
  end
  return nil
end

--- Tells whether a branch was just created: it tracks nothing and holds no commit of its own yet.
---@param facts { upstream: boolean, unpushed: integer }
---@return boolean
function M.is_fresh(facts)
  return not facts.upstream and facts.unpushed == 0
end

--- Returns the steps git already shows as done. A pushed branch also counts as committed, since
--- its commits are on the remote and no longer read as unpushed.
---@param facts { upstream: boolean, unpushed: integer }
---@return table<string, boolean>
function M.reached(facts)
  return { committed = facts.upstream or facts.unpushed > 0, pushed = facts.upstream }
end

--- Adds the steps just reached to the ones already done. Steps never undo themselves.
---@param done table<string, boolean>
---@param reached table<string, boolean>
---@return table<string, boolean>
function M.advance(done, reached)
  local next_done = {}
  for _, step in ipairs(M.STEPS) do
    next_done[step] = (done[step] or reached[step]) or nil
  end
  return next_done
end

--- Counts the steps the branch still owes, the boss's health.
---@param done table<string, boolean>
---@return integer
function M.left(done)
  local left = 0
  for _, step in ipairs(M.STEPS) do
    if not done[step] then
      left = left + 1
    end
  end
  return left
end

--- Keys a fight by repo and branch, the same branch name in two repos is two fights.
---@param root string
---@param branch string
---@return string
function M.key(root, branch)
  return root .. "\t" .. branch
end

-- a commit takes a share of what the boss can still lose, a larger one for a larger diff, and so does
-- the push. The breath it keeps is the PR's to take
M.BITES = { jab = 0.12, hook = 0.2, heavy = 0.32 }
M.PUSH_BITE = 0.2
M.BREATH = 0.15
-- the commits whose cracks a fight remembers
M.MOST_BLOWS = 12

--- How hard each commit of a fight hit. One started before they were counted knows of one at most.
---@param fight { done: table<string, boolean>, blows?: string[] }
---@return string[] keys of BITES
function M.blows(fight)
  return fight.blows or (fight.done.committed and { "hook" } or {})
end

--- What is left of the boss: every commit takes a little less than the one before and none of them
--- fells it.
---@param fight { done: table<string, boolean>, blows?: string[], worn?: number }
---@return number from 0 to 1
function M.health(fight)
  if fight.done.pr_opened then
    return 0
  end
  local standing = fight.worn or 1
  for _, power in ipairs(M.blows(fight)) do
    standing = standing * (1 - (M.BITES[power] or M.BITES.hook))
  end
  if fight.done.pushed then
    standing = standing * (1 - M.PUSH_BITE)
  end
  return M.BREATH + (1 - M.BREATH) * standing
end

--- Adds a commit's blow to a fight. The oldest cracks leave past the last few, their damage stays.
---@param fight table
---@param power string a key of BITES
---@return table fight
function M.strike(fight, power)
  local after = vim.deepcopy(fight)
  after.blows = vim.list_extend({}, M.blows(fight))
  table.insert(after.blows, power)
  after.done.committed = true
  if #after.blows > M.MOST_BLOWS then
    local oldest = table.remove(after.blows, 1)
    after.worn = (fight.worn or 1) * (1 - (M.BITES[oldest] or M.BITES.hook))
  end
  return after
end

--- Joins a moment nobody saw with the next one of the same branch, so its bar drops from where it was
--- last seen. Another branch's moment takes its place.
---@param waiting table|nil
---@param moment { boss: string, branch: string, from: integer, to: integer, banner?: string|false }
---@return table
function M.merge(waiting, moment)
  if not waiting or waiting.branch ~= moment.branch then
    return moment
  end
  return vim.tbl_extend("force", moment, { from = math.max(waiting.from, moment.from) })
end

--- Names the boss of a branch: the region's boss, then the branch it guards.
---@param boss string
---@param branch string
---@return string
function M.name(boss, branch)
  return ("%s  ·  %s"):format(boss, branch)
end

--- Keeps only the fights touched in the last FORGET_AFTER_DAYS days.
---@param fights table<string, { day: string }>
---@param today string YYYY-MM-DD
---@return table<string, { day: string }>
function M.prune(fights, today)
  local function epoch(day)
    local y, m, d = day:match("^(%d+)-(%d+)-(%d+)$")
    return y
      and os.time({
        year = tonumber(y) --[[@as integer]],
        month = tonumber(m) --[[@as integer]],
        day = tonumber(d) --[[@as integer]],
        hour = 12,
      })
  end
  local now = epoch(today)
  local kept = {}
  for key, fight in pairs(fights) do
    local touched = type(fight.day) == "string" and epoch(fight.day)
    if touched and now - touched <= M.FORGET_AFTER_DAYS * 86400 then
      kept[key] = fight
    end
  end
  return kept
end

return M
