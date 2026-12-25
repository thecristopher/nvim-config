-- Start from the current index (including partial hunks). Preview any additions
-- with a private index. Only submit can stage files in the real one.
local actions = require("yggdrasil.git.actions")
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

function M.selection(root)
  local branch = run(root, { "symbolic-ref", "--short", "HEAD" })
  if not branch then
    return
  end
  local original = snapshot(root)
  if not original then
    return
  end
  local raw = run(root, { "status", "--porcelain=v1", "-z", "--untracked-files=all" })
  if not raw then
    return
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

function M.prepare(plan)
  local root = plan.root
  local branch = run(root, { "symbolic-ref", "--short", "HEAD" })
  local base = snapshot(root)
  if
    not branch
    or not base
    or (plan.original and base ~= plan.original)
    or (plan.branch and vim.trim(branch) ~= plan.branch)
  then
    return
  end
  local ctx = {
    root = root,
    branch = vim.trim(branch),
    head = run(root, { "rev-parse", "HEAD" }),
    base = base,
    skipped = {},
  }
  local index
  local paths = plan.paths
  if paths and #paths > 0 then
    ctx.paths, ctx.skipped = paths, plan.skipped or {}
    index = vim.fn.tempname()
    if
      not run(root, { "read-tree", base }, index)
      or not run(root, vim.list_extend({ "--literal-pathspecs", "add", "-A", "--" }, paths), index)
    then
      vim.fn.delete(index)
      return
    end
  end
  ctx.tree = snapshot(root, index)
  if not plan.tree then
    ctx.log = vim.trim(run(root, { "log", "--oneline", "-5" }) or "")
  end
  ctx.diff = run(root, { "diff", "--cached", "--no-color" }, index)
  if index then
    vim.fn.delete(index)
  end
  if ctx.tree and ctx.diff and ctx.diff ~= "" then
    return ctx
  end
end

function M.stage(ctx)
  local fresh = M.prepare(ctx)
  if
    not fresh
    or fresh.branch ~= ctx.branch
    or fresh.head ~= ctx.head
    or fresh.base ~= ctx.base
    or fresh.tree ~= ctx.tree
  then
    return false
  end
  if ctx.buf and not vim.api.nvim_buf_is_valid(ctx.buf) then
    return false
  end
  if ctx.paths then
    if ctx.on_stage then
      ctx.on_stage()
    end
    if
      not run(ctx.root, vim.list_extend({ "--literal-pathspecs", "add", "-A", "--" }, ctx.paths))
    then
      return false
    end
  end
  return snapshot(ctx.root) == ctx.tree
end
return M
