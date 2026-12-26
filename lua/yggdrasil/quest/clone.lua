-- Gets a clone ready for a ticket: on its default branch and up to date. It never touches work that
-- is not committed and never merges, a clone that cannot move forward cleanly is left as it is.
local M = {}

local actions = require("yggdrasil.quest.actions")
local key_of = actions.key_of

local TIMEOUT_MS = 60000
local GH_TIMEOUT_MS = 10000

local function run(dir, args)
  return coroutine.yield(
    vim.list_extend({ "git", "-C", dir }, args),
    { text = true, timeout = TIMEOUT_MS }
  )
end

local function git(dir, args)
  local result = run(dir, args)
  if result.code ~= 0 then
    return nil, vim.trim(result.stderr or "")
  end
  return vim.trim(result.stdout or "")
end

local function update(dir, base)
  local steps = { { "switch", base }, { "merge", "--ff-only", "origin/" .. base } }
  for _, args in ipairs(steps) do
    local ok, err = git(dir, args)
    if not ok then
      return nil, ("git %s failed: %s"):format(args[1], err)
    end
  end
  return true
end

local function default_base(dir)
  return require("yggdrasil.git").default_branch(function(args)
    return (git(dir, args))
  end)
end

-- files a commit always leaves out, like an untracked .env, are no work left to commit
local function changes_in(dir)
  local result = run(dir, { "status", "--porcelain=v1", "-z", "--untracked-files=all" })
  return actions.pending(require("yggdrasil.git.actions").parse_status(result.stdout))
end

local function go_to(dir, branch)
  local args = { "switch", branch.name }
  if branch.remote then
    args = { "switch", "-c", branch.name, "--track", "origin/" .. branch.name }
  end
  local ok, err = git(dir, args)
  if not ok then
    return nil, "git switch failed: " .. err
  end
  return { branch = branch.name }
end

-- what GitHub knows of a branch's PRs, nil when it cannot answer
local function pulls_of(dir, name)
  if vim.fn.executable("gh") == 0 then
    return nil
  end
  local fields = "state,baseRefName,headRefOid"
  local result = coroutine.yield(
    { "gh", "pr", "list", "--head", name, "--state", "all", "--json", fields },
    { text = true, timeout = GH_TIMEOUT_MS, cwd = dir }
  )
  return result.code == 0 and actions.branch_pulls(result.stdout) or nil
end

local function contains(dir, commit, tip)
  return git(dir, { "merge-base", "--is-ancestor", tip, commit }) ~= nil
end

-- in the base through a merge commit. A branch nobody committed to yet sits on the base's own line,
-- and that one is still to be used
local function merged_in(dir, tip, base)
  if not contains(dir, "origin/" .. base, tip) then
    return false
  end
  local line = git(dir, { "rev-list", "--first-parent", "origin/" .. base })
  return line ~= nil and not line:find(tip, 1, true)
end

local function landed(dir, tip, heads, base)
  for _, head in ipairs(heads) do
    if head == tip or contains(dir, head, tip) then
      return true
    end
  end
  return merged_in(dir, tip, base)
end

-- whether all a branch has, here and on origin, is already in the base, so new work starts over. Any
-- doubt keeps the branch
local function is_merged(dir, name, base)
  if not base then
    return false
  end
  local pulls = pulls_of(dir, name) or {}
  if actions.has_open(pulls) then
    return false
  end
  local heads = actions.merged_heads(pulls, base)
  local found = false
  for _, side in ipairs({ "refs/heads/", "refs/remotes/origin/" }) do
    local tip = git(dir, { "rev-parse", "--verify", "--quiet", side .. name })
    if tip and not landed(dir, tip, heads, base) then
      return false
    end
    found = found or tip ~= nil
  end
  return found
end

-- the branches of a ticket still to be used and the names of the merged ones. The ones only origin has
-- count once every local one is merged
local function sorted_branches(job, base)
  local answer =
    git(job.dir, { "for-each-ref", "--format=%(refname)", "refs/heads", "refs/remotes/origin" })
  local refs, merged = vim.split(answer or "", "\n", { trimempty = true }), {}
  while true do
    local found, gone = actions.branches_of(refs, job.key), {}
    found = vim.tbl_filter(function(branch)
      gone[branch.name] = is_merged(job.dir, branch.name, base) or nil
      return not gone[branch.name]
    end, found)
    if #found > 0 or next(gone) == nil then
      return found, merged
    end
    vim.list_extend(merged, vim.tbl_keys(gone))
    refs = vim.tbl_filter(function(ref)
      return not gone[ref:match("^refs/heads/(.+)$") or ref:match("^refs/remotes/origin/(.+)$")]
    end, refs)
  end
end

-- the branch the ticket already has, or the ones to choose from, and the names of the merged ones
local function own_branch(job, base)
  local found, merged = sorted_branches(job, base)
  if #found > 1 then
    return { choices = found }
  end
  if found[1] then
    return go_to(job.dir, found[1])
  end
  return nil, nil, merged
end

-- work left on a merged branch is never moved off it
local function keeps(job, branch)
  return key_of(branch) == job.key
    and (changes_in(job.dir) > 0 or not is_merged(job.dir, branch, default_base(job.dir)))
end

local function prepare(job)
  local name = vim.fs.basename(job.dir)
  local branch = git(job.dir, { "symbolic-ref", "--short", "HEAD" })
  if not branch then
    return nil, name .. " is not on a branch. Switch to one and press Enter again."
  end
  if keeps(job, branch) then
    return { branch = branch }
  end
  local changes = git(job.dir, { "status", "--porcelain", "--untracked-files=no" })
  if changes ~= "" then
    return nil,
      ("%s has uncommitted changes on %s. Commit or stash them and press Enter again."):format(
        name,
        branch
      )
  end
  if job.branch then
    return go_to(job.dir, job.branch)
  end
  local fetched, err = git(job.dir, { "fetch", "origin" })
  if not fetched then
    return nil, "git fetch failed: " .. err
  end
  local base = default_base(job.dir)
  local place, refused, merged = own_branch(job, base)
  if place or refused then
    return place, refused
  end
  if not base then
    return nil, "Could not find the default branch of " .. name
  end
  local updated, problem = update(job.dir, base)
  if not updated then
    return nil, problem
  end
  return { branch = base, base = base, merged = merged and merged[1] and merged or nil }
end

local function next_step(job)
  local branch = git(job.dir, { "symbolic-ref", "--short", "HEAD" })
  local base = default_base(job.dir)
  if not branch or not base then
    return nil
  end
  local ahead = git(job.dir, { "rev-list", "--count", ("origin/%s..HEAD"):format(base) })
  return actions.build_step({
    on_branch = key_of(branch) == job.key,
    changes = changes_in(job.dir),
    ahead = tonumber(ahead) or 0,
  })
end

--- What the clone of a ticket needs next. It only reads.
---@param dir string
---@param key string
---@param done fun(step: "commit"|"publish"|nil)
function M.step(dir, key, done)
  require("yggdrasil.git.request")(next_step, { dir = dir, key = key }, done)
end

local function choose(job, choices, again, done)
  vim.ui.select(choices, {
    prompt = "Branch of " .. job.key,
    format_item = function(branch)
      return branch.name .. (branch.remote and "  (origin)" or "")
    end,
  }, function(branch)
    if not branch then
      return done(nil, job.key .. " has several branches. Press Enter again and choose one.")
    end
    again(branch)
  end)
end

--- Leaves a clone on the ticket's own branch when it has one, asking when there are several, or else
--- on its updated default branch. A branch already merged there counts as none.
---@param dir string
---@param key string
---@param done fun(place: { branch: string, base?: string, merged?: string[] }|nil, problem: string|nil)
function M.prepare(dir, key, done)
  local function attempt(branch)
    local job = { dir = dir, key = key, branch = branch }
    require("yggdrasil.git.request")(prepare, job, function(place, problem)
      if place and place.choices then
        return choose(job, place.choices, attempt, done)
      end
      done(place, not place and (problem or "Git did not answer") or nil)
    end)
  end
  attempt()
end

return M
