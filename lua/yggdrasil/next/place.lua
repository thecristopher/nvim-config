-- Where the work of a clone stands: its branch, what is not committed and its PR. It only reads.
local actions = require("yggdrasil.next.actions")

local M = {}

local PULL_SECONDS = 5 * 60
-- a GitHub that did not answer is asked again soon, but not on every save
local RETRY_SECONDS = 30

---@type table<string, { until_time: integer, pull?: NextPull, unknown?: boolean }>
local pulls = {}

local function run(argv, dir)
  local result = coroutine.yield(argv, { text = true, timeout = 20000, cwd = dir })
  return result.code == 0 and vim.trim(result.stdout or "") or nil
end

local function ask_github(dir, branch)
  if vim.fn.executable("gh") == 0 then
    return nil
  end
  local fields = "number,url,state"
  local raw = run(
    { "gh", "pr", "list", "--head", branch, "--state", "all", "--limit", "1", "--json", fields },
    dir
  )
  local ok, list = pcall(vim.json.decode, raw or "")
  return ok and type(list) == "table" and list or nil
end

-- a branch of yours that was published may have a PR opened anywhere, so GitHub is asked now and then
local function pull_of(dir, branch)
  local id = dir .. "\n" .. branch
  local known = pulls[id]
  if not known or os.time() >= known.until_time then
    local list = ask_github(dir, branch)
    known = {
      until_time = os.time() + (list and PULL_SECONDS or RETRY_SECONDS),
      pull = list and list[1],
      unknown = list == nil,
    }
    pulls[id] = known
  end
  return known.pull, known.unknown
end

local function read(dir)
  local function git(args)
    return run(vim.list_extend({ "git", "--no-optional-locks", "-C", dir }, args))
  end
  local repo =
    actions.status(git({ "status", "--porcelain=v2", "--branch", "--untracked-files=all" }) or "")
  if not repo then
    return nil
  end
  repo.base = require("yggdrasil.git").default_branch(git)
  if not repo.base or repo.base == repo.branch then
    return repo
  end
  local function missing_from(branch)
    return tonumber(git({ "rev-list", "--count", ("origin/%s..HEAD"):format(branch) }))
  end
  repo.ahead = missing_from(repo.base) or 0
  -- against the branch's own remote, since a new branch often still tracks its base
  local unpushed = missing_from(repo.branch)
  if unpushed then
    repo.unpushed = unpushed
    repo.pull, repo.pull_unknown = pull_of(dir, repo.branch)
  end
  return repo
end

--- Forgets what GitHub said, after a PR was published.
function M.forget()
  pulls = {}
end

---@param dir string
---@param done fun(repo: NextRepo|nil)
function M.read(dir, done)
  require("yggdrasil.git.request")(read, dir, done)
end

return M
