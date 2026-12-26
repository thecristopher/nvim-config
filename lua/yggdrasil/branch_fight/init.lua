-- A new branch of work brings the region's boss: creating a feature/, bugfix/, hotfix/, dev/ or
-- develop/ branch calls it, and its commits, its first push and its PR each land a hit, the
-- PR fells it. The bar only shows at those moments. Fights live in yggdrasil_branch_fights.json in
-- state, keyed by repo and branch, so they carry over between sessions.
local actions = require("yggdrasil.branch_fight.actions")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_branch_fights.json"
-- the branch last seen per repo, so entering a buffer only asks git when the branch moved
local seen = {}
-- the bar counts health in points, so every commit takes some
local PEAK = 100
-- the moment nobody could see, kept for the next page of code
local waiting

-- the fights by actions.key, as any editor left them
local function read()
  return require("yggdrasil.utils").read_json_state(state_file) or {}
end

local function today()
  return tostring(os.date("%Y-%m-%d"))
end

-- changes one fight over the newest file, so another editor's blows are never lost
---@param key string
---@param change fun(fight: table|nil): table|nil the fight after it, nil when it is over
---@param done? fun(saved: boolean)
local function update(key, change, done)
  require("yggdrasil.state").update(state_file, function(fights)
    local fight = change(fights[key])
    if fight then
      fight.day = today()
    end
    fights[key] = fight
    return actions.prune(fights, today())
  end, done)
end

-- two quick questions to git: does the branch track a remote, and how many commits only live here
local function ask_git(root, callback)
  vim.system(
    { "git", "-C", root, "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" },
    { text = true },
    function(upstream)
      vim.system(
        { "git", "-C", root, "rev-list", "--count", "HEAD", "--not", "--remotes" },
        { text = true },
        vim.schedule_wrap(function(count)
          if count.code == 0 then
            callback({
              upstream = upstream.code == 0,
              unpushed = tonumber(vim.trim(count.stdout)) or 0,
            })
          end
        end)
      )
    end
  )
end

local function points(health)
  return math.floor(health * PEAK + 0.5)
end

-- the boss that called the branch out, or today's on a fight from before they were remembered
local function boss_of(fight)
  return fight and fight.boss or require("yggdrasil.boss").guard()
end

local function full_name(boss, branch)
  return actions.name(require("yggdrasil.boss").titled(boss), branch)
end

-- the bar only stands over code: a hit that lands under the HUD, Claude's panel or a draft waits
local function show(moment)
  waiting = actions.merge(waiting, moment)
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" then
    return
  end
  local due = waiting
  waiting = nil
  require("yggdrasil.boss").moment(buf, {
    name = full_name(due.boss, due.branch),
    from = due.from,
    to = due.to,
    peak = PEAK,
    banner = due.banner,
  })
end

local function begin(root, branch)
  local boss = boss_of(nil)
  local called = false
  update(actions.key(root, branch), function(fight)
    -- another editor on the same branch may have called it a moment ago
    called = fight == nil
    return fight or { done = {}, boss = boss }
  end, function(saved)
    if not saved or not called then
      return
    end
    show({ boss = boss, branch = branch, from = PEAK, to = PEAK })
    if vim.g.yggdrasil_boss ~= false then
      require("yggdrasil.voice").say("boss_appeared")
    end
  end)
end

-- lands the hits for every step reached since the last look, nothing when none was. The banner is false
-- when the caller celebrates, and seen when a scene already showed the hit
---@return boolean felled
local function land(root, branch, reached, banner, seen_already)
  local key = actions.key(root, branch)
  local fight = read()[key]
  if not fight then
    return false
  end
  local before, owed = actions.health(fight), actions.left(fight.done)
  fight.done = actions.advance(fight.done, reached)
  local left = actions.left(fight.done)
  if left == owed then
    return false
  end
  update(key, function(fresh)
    if left == 0 or not fresh then
      return nil
    end
    fresh.done = actions.advance(fresh.done, reached)
    return fresh
  end)
  if not seen_already then
    show({
      boss = boss_of(fight),
      branch = branch,
      from = points(before),
      to = points(actions.health(fight)),
      banner = banner,
    })
  end
  return left == 0
end

--- Looks at the repo's branch: a fresh branch of work calls its boss, and a branch already in a
--- fight takes a hit for its first commit or push made since the last look.
---@param root string|nil repo root, the current one when nil
function M.check(root)
  root = root or require("yggdrasil.repos").root()
  local branch = root and require("yggdrasil.repos").branch(root)
  if not root or not branch or not actions.kind(branch) then
    return
  end
  seen[root] = branch
  ask_git(root, function(facts)
    if read()[actions.key(root, branch)] then
      return land(root, branch, actions.reached(facts))
    end
    if actions.is_fresh(facts) then
      begin(root, branch)
    end
  end)
end

--- Who a branch fights and what is left of them. A branch without a fight meets today's boss whole.
---@param root string|nil
---@param branch string
---@return BattleFoe
function M.foe(root, branch)
  local key = actions.key(root or "", branch)
  local fight = read()[key]
  local boss = boss_of(fight)
  return {
    boss = boss,
    name = full_name(boss, branch),
    health = fight and actions.health(fight) or 1,
    scars = fight and actions.blows(fight) or {},
    seed = require("yggdrasil.utils").hash(key),
  }
end

--- Lands a commit made from the editor on the branch's boss, as hard as its diff.
---@param root string
---@param branch string
---@param power "jab"|"hook"|"heavy"
---@return { foe: BattleFoe, left: number, show: fun() }|nil blow the boss before it and the health after, show
---draws it on the bar when no scene did. nil on a branch without a fight
function M.strike(root, branch, power)
  local key = actions.key(root, branch)
  local fight = read()[key]
  if not fight then
    return nil
  end
  local foe = M.foe(root, branch)
  local struck = actions.strike(fight, power)
  update(key, function(fresh)
    return fresh and actions.strike(fresh, power)
  end)
  local left = actions.health(struck)
  return {
    foe = foe,
    left = left,
    show = function()
      show({ boss = foe.boss, branch = branch, from = points(foe.health), to = points(left) })
    end,
  }
end

--- Lands the last hit when the branch's PR opens. The PR's own banner celebrates it.
---@param root string
---@param branch string
---@param seen_already? boolean a scene showed it, so the bar stays away
---@return string|nil name the boss just felled, nil when the branch had no fight left
---@return string|nil boss its name in the lore
function M.pr_opened(root, branch, seen_already)
  local boss = boss_of(read()[actions.key(root, branch)])
  local all = { committed = true, pushed = true, pr_opened = true }
  if land(root, branch, all, false, seen_already) then
    return full_name(boss, branch), boss
  end
  return nil
end

local function entered(buf)
  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end
  local root = require("yggdrasil.repos").root(vim.fs.dirname(vim.api.nvim_buf_get_name(buf)))
  -- reading HEAD is a single small file, git only runs when the branch changed under us
  if root and seen[root] ~= require("yggdrasil.repos").branch(root) then
    M.check(root)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_branch_fight", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(ev)
      -- the first frame never waits on git
      if vim.v.vim_did_enter == 1 then
        vim.schedule(function()
          entered(ev.buf)
        end)
      end
    end,
  })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function()
      vim.schedule(function()
        if waiting then
          show(waiting)
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd("VimEnter", {
    group = group,
    once = true,
    callback = function()
      vim.defer_fn(M.check, 2000)
    end,
  })
  -- a commit, push or checkout made in another terminal shows up when the editor gets focus back
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      M.check()
    end,
  })
end

return M
