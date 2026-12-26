-- Start from the current index (including partial hunks). Preview any additions
-- with a private index. Only submit can stage files in the real one.
local actions = require("yggdrasil.git.actions")
local words = require("yggdrasil.commit.actions")
local M = {}

-- Resume only on the main loop. A large diff or slow clean filter must not freeze typing.
local function run(root, args, index)
  local command = vim.list_extend({ "git", "-C", root }, args)
  local opts = { timeout = 30000, env = index and { GIT_INDEX_FILE = index } or nil }
  local res = coroutine.yield(command, opts)
  if res.code == 0 then
    return res.stdout
  end
end

M.request = require("yggdrasil.git.request")

local function snapshot(root, index)
  local tree = run(root, { "write-tree" }, index)
  return tree and vim.trim(tree)
end

-- the names git separates with NUL
local function names(root, args, index)
  return vim.split(run(root, args, index) or "", "\0", { trimempty = true })
end

-- asked only once something failed, so a commit that can start never waits for it
local function obstacle(root)
  local dir = vim.trim(run(root, { "rev-parse", "--absolute-git-dir" }) or "")
  local function busy_with(name)
    return dir ~= "" and vim.uv.fs_stat(dir .. "/" .. name) ~= nil
  end
  return words.blocked({
    detached = run(root, { "symbolic-ref", "--quiet", "HEAD" }) == nil,
    rebasing = busy_with("rebase-merge") or busy_with("rebase-apply"),
    conflicts = names(root, { "diff", "--name-only", "--diff-filter=U", "-z" }),
  })
end

--- What a commit could take from a repo.
---@param root string
---@return table|nil plan
---@return string|nil problem why no commit can start
function M.selection(root)
  local branch = run(root, { "symbolic-ref", "--short", "HEAD" })
  local original = branch and snapshot(root)
  local raw = original and run(root, { "status", "--porcelain=v1", "-z", "--untracked-files=all" })
  if not branch or not raw then
    return nil, obstacle(root)
  end
  local entries = actions.parse_status(raw)
  local paths, skipped = actions.related(entries)
  local staged = false
  for _, entry in ipairs(entries) do
    local status = entry.code:sub(1, 1)
    if status ~= " " and status ~= "?" then
      staged = true
    end
  end
  return {
    root = root,
    branch = vim.trim(branch),
    original = original,
    staged = staged,
    paths = paths,
    skipped = skipped,
  }
end

--- What a commit could take, to choose its files again. What a rejected try of the draft staged leaves
--- the index first, or files left out this time would be committed anyway.
---@param ctx table the draft's context
---@return table|nil plan
---@return string|nil problem
function M.reselect(ctx)
  local ours = ctx.before and snapshot(ctx.root) == ctx.base
  if ours and run(ctx.root, { "read-tree", "-m", ctx.before }) then
    ctx.base, ctx.before = ctx.before, nil
  end
  return M.selection(ctx.root)
end

-- whether the branch or the staged files are no longer the ones the plan was made on
local function moved_on(plan, branch, base)
  return (plan.original and base ~= plan.original) or (plan.branch and branch ~= plan.branch)
end

-- an index of its own with the whole files on top of what is staged, nil when Git refuses them
local function index_with(root, base, paths)
  local index = vim.fn.tempname()
  local add = vim.list_extend({ "--literal-pathspecs", "add", "-A", "--" }, paths)
  if run(root, { "read-tree", base }, index) and run(root, add, index) then
    return index
  end
  vim.fn.delete(index)
end

--- Previews the commit a plan makes, in an index of its own.
---@param plan table
---@return table|nil ctx the draft's context
---@return string|nil problem
function M.prepare(plan)
  local root = plan.root
  local branch = vim.trim(run(root, { "symbolic-ref", "--short", "HEAD" }) or "")
  local base = snapshot(root)
  if branch == "" or not base or moved_on(plan, branch, base) then
    return nil, obstacle(root) or "The branch or the staged files changed meanwhile. Try again."
  end
  local ctx = {
    root = root,
    branch = branch,
    head = run(root, { "rev-parse", "HEAD" }),
    base = base,
    skipped = {},
  }
  local index
  local paths = plan.paths
  if paths and #paths > 0 then
    ctx.paths, ctx.skipped = paths, plan.skipped or {}
    index = index_with(root, base, paths)
    if not index then
      return
    end
  end
  ctx.tree = snapshot(root, index)
  if not plan.tree then
    ctx.log = vim.trim(run(root, { "log", "--oneline", "-5" }) or "")
  end
  ctx.diff = run(root, { "diff", "--cached", "--no-color", "--no-ext-diff" }, index)
  ctx.new = names(root, { "diff", "--cached", "--name-only", "--diff-filter=A", "-z" }, index)
  if index then
    vim.fn.delete(index)
  end
  if ctx.tree and ctx.diff and ctx.diff ~= "" then
    return ctx
  end
end

-- what the draft would commit right now. A hook may ask for a fix in a file nobody had touched, so a
-- draft of every related change looks for them again once a commit was rejected
local function look_again(ctx)
  local plan = {
    root = ctx.root,
    branch = ctx.branch,
    paths = ctx.paths,
    skipped = ctx.skipped,
    tree = ctx.tree,
  }
  if ctx.rejected and ctx.whole then
    local now = M.selection(ctx.root)
    if not now then
      return
    end
    plan.paths, plan.skipped = now.paths, now.skipped
  end
  return M.prepare(plan)
end

--- Stages what the draft showed, only when it is still what a commit would take.
---@param ctx table the draft's context
---@return boolean ready
---@return table|nil fresh what a commit would take now, when only the changes differ from the draft
function M.stage(ctx)
  local fresh = look_again(ctx)
  if not fresh or fresh.branch ~= ctx.branch or fresh.head ~= ctx.head then
    return false
  end
  if fresh.base ~= ctx.base or fresh.tree ~= ctx.tree then
    return false, fresh
  end
  if ctx.buf and not vim.api.nvim_buf_is_valid(ctx.buf) then
    return false
  end
  if fresh.paths then
    if ctx.on_stage then
      ctx.on_stage(#fresh.paths)
    end
    if
      not run(ctx.root, vim.list_extend({ "--literal-pathspecs", "add", "-A", "--" }, fresh.paths))
    then
      return false
    end
  end
  return snapshot(ctx.root) == ctx.tree
end
return M
