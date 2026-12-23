-- Gets a clone ready for a ticket: on its default branch and up to date. It never touches work that
-- is not committed and never merges, a clone that cannot move forward cleanly is left as it is.
local M = {}

local key_of = require("yggdrasil.quest.actions").key_of

local TIMEOUT_MS = 60000

local function git(dir, args)
  local result = coroutine.yield(
    vim.list_extend({ "git", "-C", dir }, args),
    { text = true, timeout = TIMEOUT_MS }
  )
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

local function prepare(job)
  local name = vim.fs.basename(job.dir)
  local branch = git(job.dir, { "symbolic-ref", "--short", "HEAD" })
  if not branch then
    return nil, name .. " is not on a branch. Switch to one and press Enter again."
  end
  if key_of(branch) == job.key then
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
  local fetched, err = git(job.dir, { "fetch", "origin" })
  if not fetched then
    return nil, "git fetch failed: " .. err
  end
  local base = require("yggdrasil.git").default_branch(function(args)
    return (git(job.dir, args))
  end)
  if not base then
    return nil, "Could not find the default branch of " .. name
  end
  local updated, problem = update(job.dir, base)
  if not updated then
    return nil, problem
  end
  return { branch = base, base = base }
end

--- Leaves a clone on its updated default branch, or on the ticket's own branch when it is there.
---@param dir string
---@param key string
---@param done fun(place: { branch: string, base?: string }|nil, problem: string|nil)
function M.prepare(dir, key, done)
  require("yggdrasil.git.request")(prepare, { dir = dir, key = key }, function(place, problem)
    done(place, not place and (problem or "Git did not answer") or nil)
  end)
end

return M
