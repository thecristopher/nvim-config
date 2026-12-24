-- Where the work of a clone stands: its branch, what is not committed and its PR. It only reads.
local actions = require("yggdrasil.next.actions")

local M = {}

local PULL_SECONDS = 5 * 60

---@type table<string, { at: integer, pull?: table }>
local pulls = {}

local function run(argv, dir)
  local result = coroutine.yield(argv, { text = true, timeout = 20000, cwd = dir })
  return result.code == 0 and vim.trim(result.stdout or "") or nil
end

-- a branch of yours that was published may have a PR opened anywhere, so GitHub is asked now and then
local function pull_of(dir, branch)
  local id = dir .. "\n" .. branch
  local known = pulls[id]
  if known and os.time() - known.at < PULL_SECONDS then
    return known.pull
  end
  if vim.fn.executable("gh") == 0 then
    return nil
  end
  local fields = "number,url,state"
  local raw = run(
    { "gh", "pr", "list", "--head", branch, "--state", "all", "--limit", "1", "--json", fields },
    dir
  )
  local ok, list = pcall(vim.json.decode, raw or "")
  local pull = ok and type(list) == "table" and list[1] or nil
  pulls[id] = { at = os.time(), pull = pull }
  return pull
end

local function read(dir)
  local function git(args)
    return run(vim.list_extend({ "git", "--no-optional-locks", "-C", dir }, args))
  end
  local repo = actions.status(git({ "status", "--porcelain=v2", "--branch" }) or "")
  if not repo then
    return nil
  end
  repo.base = require("yggdrasil.git").default_branch(git)
  if not repo.base or repo.base == repo.branch then
    return repo
  end
  repo.ahead = tonumber(git({ "rev-list", "--count", ("origin/%s..HEAD"):format(repo.base) })) or 0
  if git({ "rev-parse", "--verify", "--quiet", "refs/remotes/origin/" .. repo.branch }) then
    repo.pull = pull_of(dir, repo.branch)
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
