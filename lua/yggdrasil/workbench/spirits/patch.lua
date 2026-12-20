-- Transfer a reviewed text patch into the destination working tree. Never stage it.
local M = {}
local api = vim.api
local request = require("yggdrasil.git.request")
local spirits = require("yggdrasil.workbench.spirits.git")

local function git(root, args, input, noindex)
  local cmd = vim.list_extend(
    { "git", "--no-pager", "--no-optional-locks", "--literal-pathspecs", "-C", root },
    args
  )
  local res = coroutine.yield(cmd, { timeout = 30000, stdin = input })
  if res.code ~= 0 and not (noindex and res.code == 1) then
    local why = vim.trim(res.stderr or "")
    error(why ~= "" and why or "Git could not verify the patch", 0)
  end
  return res.stdout or ""
end

local function check(condition, msg)
  if not condition then
    error(msg, 0)
  end
end

local function run(fn, done)
  request(function()
    local ok, value = pcall(fn)
    if not ok then
      return nil, tostring(value)
    end
    return value
  end, nil, done)
end

local function real(path)
  return vim.fs.normalize(vim.uv.fs_realpath(path) or path)
end

local function destination(item)
  local root = real(item.root)
  check(
    not vim.startswith(root .. "/", real(spirits.directory) .. "/"),
    "Open Spirit Summons from the destination repository"
  )
  local top = vim.trim(git(root, { "rev-parse", "--show-toplevel" }))
  check(real(top) == root, "The destination checkout moved")
  local identity = git(root, { "rev-parse", "--verify", "HEAD" })
  local branch = vim.trim(git(root, { "rev-parse", "--abbrev-ref", "HEAD" }))
  return { root = root, head = vim.trim(identity), branch = branch, item = item }
end

local function files(item)
  local ctx = destination(item)
  ctx.files = {}
  local seen = {}
  local function collect(out, extra)
    for path in out:gmatch("[^%z]+") do
      if not seen[path] then
        table.insert(ctx.files, { path = path, extra = extra })
        seen[path] = true
      end
    end
  end
  collect(
    git(item.path, {
      "diff",
      "--no-ext-diff",
      "--no-textconv",
      "--no-renames",
      "--name-only",
      "-z",
      item.base,
      "--",
    }),
    false
  )
  collect(git(item.path, { "ls-files", "--others", "--exclude-standard", "-z" }), true)
  return ctx
end

function M.list(item, done)
  spirits.verify(item, function(valid, err)
    if not valid then
      return done(nil, err)
    end
    run(function()
      return files(item)
    end, done)
  end)
end

-- Reject special files and symlinked ancestors on both sides before reading a patch.
local function ordinary(root, path)
  check(
    path ~= "" and not path:find("[%c]") and not vim.startswith(path, "/"),
    "Unsupported file name"
  )
  local cursor = root
  for part in path:gmatch("[^/]+") do
    check(part ~= ".." and part ~= "." and part:lower() ~= ".git", "Invalid path")
    cursor = cursor .. "/" .. part
    local stat = vim.uv.fs_lstat(cursor)
    if stat then
      if cursor == root .. "/" .. path then
        check(
          stat.type == "file" and stat.size <= 2097152,
          "Choose a regular text file up to 2 MiB"
        )
      else
        check(stat.type == "directory", "Cannot follow links in a file path")
      end
    end
  end
end

local function read(ctx, file)
  local item = ctx.item
  local path = file.path
  ordinary(item.path, path)
  local args = {
    "diff",
    "--no-ext-diff",
    "--no-textconv",
    "--no-color",
    "--no-renames",
    "--src-prefix=a/",
    "--dst-prefix=b/",
    "--full-index",
    "--unified=3",
  }
  if file.extra then
    vim.list_extend(args, { "--no-index", "--", "/dev/null", path })
  else
    vim.list_extend(args, { item.base, "--", path })
  end
  local patch = git(item.path, args, nil, file.extra)
  check(
    #patch > 0 and #patch <= 4194304 and not patch:find("%z"),
    "Change missing, binary or too large to preview"
  )
  return patch
end

function M.split(patch)
  local parts = {}
  local first = patch:find("\n@@ ", 1, true)
  local header = first and patch:sub(1, first) or patch
  if
    header:find("Binary files ", 1, true)
    or header:find(" 160000\n", 1, true)
    or header:find(" 120000\n", 1, true)
    or header:find("\ndiff %-%-git ")
  then
    return
  end
  -- A file creation, deletion or mode change must be reviewed as one operation.
  if
    not first
    or header:find("\nnew file mode ")
    or header:find("\ndeleted file mode ")
    or header:find("\nold mode ")
  then
    return "", { patch }
  end
  while first do
    local next_start = patch:find("\n@@ ", first + 4, true)
    table.insert(parts, patch:sub(first + 1, next_start or #patch))
    first = next_start
  end
  return header, parts
end

function M.preview(ctx, file, done)
  run(function()
    local patch = read(ctx, file)
    local header, parts = M.split(patch)
    check(parts, "Cannot transfer a binary, link or submodule")
    return { ctx = ctx, file = file, patch = patch, header = header, parts = parts }
  end, done)
end

local function unsaved(path)
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if
      api.nvim_buf_is_loaded(buf)
      and vim.bo[buf].modified
      and real(api.nvim_buf_get_name(buf)) == path
    then
      return true
    end
  end
  return false
end

local function apply(plan, patch, alive)
  local ctx, file = plan.ctx, plan.file
  local item, root, path = ctx.item, ctx.root, file.path
  local target = root .. "/" .. path
  local stats = git(root, { "apply", "--numstat", "-z", "-" }, patch)
  check(
    stats:match("^%d+\t%d+\t([^%z]+)%z$") == path,
    "The patch must affect only the selected text file"
  )
  check(read(ctx, file) == plan.patch, "Spirit changes moved since preview. Reopen the file.")
  local current = destination(item)
  check(
    current.head == ctx.head and current.branch == ctx.branch and current.root == root,
    "Destination revision or branch changed"
  )
  ordinary(root, path)
  local dirty = git(
    root,
    { "status", "--porcelain=v1", "--ignored", "--untracked-files=all", "-z", "--", path }
  )
  check(dirty == "", "The destination file has local changes or already exists")
  local moved = git(root, {
    "diff",
    "--no-ext-diff",
    "--no-textconv",
    "--name-only",
    "-z",
    item.base,
    ctx.head,
    "--",
    path,
  })
  check(moved == "", "This file changed upstream since the spirit's base revision")
  git(root, { "apply", "--check", "--whitespace=nowarn", "-" }, patch)
  check(
    not unsaved(target) and not unsaved(item.path .. "/" .. path),
    "Save or resolve unsaved edits first"
  )
  check(not alive or alive(), "Review closed. No changes applied.")
  git(root, { "apply", "--whitespace=nowarn", "-" }, patch)
  return target
end

function M.apply(plan, selected, done, alive)
  -- git apply searches near the post-image line. Account for the net lines in
  -- skipped hunks or a repeated context can match at the wrong occurrence.
  local picked, skipped = {}, 0
  for i, part in ipairs(plan.parts) do
    if plan.header == "" then
      if selected[i] then
        table.insert(picked, part)
      end
    else
      local prefix, before, start, after = part:match("^(@@ %-%d+,?(%d*) %+)(%d+),?(%d*) @@")
      if not start then
        return done(nil, "Unsupported hunk header")
      end
      if selected[i] then
        local tail = part:sub(#prefix + #start + 1)
        table.insert(picked, prefix .. (tonumber(start) - skipped) .. tail)
      else
        skipped = skipped + (tonumber(after) or 1) - (tonumber(before) or 1)
      end
    end
  end
  if #picked == 0 then
    return done(nil, "Select at least one change")
  end
  local patch = plan.header .. table.concat(picked)
  spirits.verify(plan.ctx.item, function(valid, err)
    if not valid then
      return done(nil, err)
    end
    run(function()
      return apply(plan, patch, alive)
    end, done)
  end)
end
return M
