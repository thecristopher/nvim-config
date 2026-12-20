-- Discover only our own linked worktrees. Git owns their lifecycle, no registry to drift.
local M = {}
M.directory = vim.fn.stdpath("data") .. "/yggdrasil/spirits"
local function canonical(path)
  return vim.fs.normalize(vim.uv.fs_realpath(path) or path)
end
local function run(root, args, done)
  local cmd = vim.list_extend({ "git", "--no-pager", "--no-optional-locks", "-C", root }, args)
  local ok, err = pcall(
    vim.system,
    cmd,
    { timeout = 60000 },
    vim.schedule_wrap(function(res)
      if res.code ~= 0 then
        local msg = vim.trim(res.stderr or "")
        return done(nil, msg ~= "" and msg or "Git operation failed")
      end
      done(res.stdout or "")
    end)
  )
  if not ok then
    done(nil, tostring(err))
  end
end

local function entry(path, folder)
  if vim.fs.dirname(path) ~= folder then
    return
  end
  local id, base, provider, skill = vim.fs.basename(path):match("^(%x+)_(%x+)_(%a+)_([a-z0-9%-]+)$")
  if
    not id
    or #id ~= 12
    or (#base ~= 40 and #base ~= 64)
    or (provider ~= "Claude" and provider ~= "Codex")
  then
    return
  end
  return { id = id, base = base, provider = provider, skill = skill, path = path }
end

function M.list(root, done)
  run(root, { "worktree", "list", "--porcelain", "-z" }, function(out, err)
    if not out then
      return done(nil, err)
    end
    local items = {}
    local folder = canonical(M.directory)
    local main = out:match("^worktree ([^%z]+)")
    for field in out:gmatch("[^%z]+") do
      local path = field:match("^worktree (.+)$")
      if path and vim.fn.isdirectory(path) == 1 then
        local item = entry(canonical(path), folder)
        if item then
          item.root = root
          item.project = main
          table.insert(items, item)
        end
      end
    end
    done(items, nil, main)
  end)
end

-- One Git listing per repository, only when the user opens or refreshes Operations.
-- The first worktree in Git's list is its primary checkout.
function M.discover(done, active)
  local folder = canonical(M.directory)
  local pending = {}
  local scan = vim.uv.fs_scandir(folder)
  if scan then
    while true do
      local name, kind = vim.uv.fs_scandir_next(scan)
      if not name then
        break
      end
      local path = folder .. "/" .. name
      if
        kind == "directory"
        and entry(path, folder)
        and vim.fn.filereadable(path .. "/.git") == 1
      then
        pending[path] = true
      end
    end
  end
  local found, failed = {}, 0
  local function step()
    if active and not active() then
      return
    end
    local path = next(pending)
    if not path then
      return done(found, failed)
    end
    pending[path] = nil
    M.list(path, function(items, _, main)
      local matched = false
      for _, item in ipairs(items or {}) do
        if item.path == path then
          matched = true
        end
      end
      if matched and main then
        for _, item in ipairs(items) do
          if pending[item.path] or item.path == path then
            pending[item.path] = nil
            item.root = main
            table.insert(found, item)
          end
        end
      else
        failed = failed + 1
      end
      step()
    end)
  end
  step()
end

function M.create(root, provider, skill, done)
  if (provider ~= "Codex" and provider ~= "Claude") or not skill:match("^[a-z0-9%-]+$") then
    return done(nil, "Invalid provider or skill")
  end
  run(root, { "rev-parse", "--verify", "HEAD^{commit}" }, function(out, err)
    if not out then
      return done(nil, err)
    end
    local base = vim.trim(out)
    if not base:match("^%x+$") then
      return done(nil, "Missing base commit")
    end
    if not pcall(vim.fn.mkdir, M.directory, "p", 448) or vim.fn.isdirectory(M.directory) == 0 then
      return done(nil, "Could not create the spirits folder")
    end
    local folder = canonical(M.directory)
    if vim.startswith(folder .. "/", canonical(root) .. "/") then
      return done(nil, "The spirits folder must be outside the repository")
    end
    local id = vim.fn.sha256(root .. vim.uv.os_getpid() .. ":" .. vim.uv.hrtime()):sub(1, 12)
    local path = folder .. "/" .. table.concat({ id, base, provider, skill }, "_")
    local item = assert(entry(path, folder))
    item.root = root
    run(root, { "worktree", "add", "--detach", path, base }, function(created, why)
      if not created then
        return done(nil, why)
      end
      done(item)
    end)
  end)
end

-- Never follow a moved checkout into a parent repository.
function M.verify(item, done)
  local known = item and entry(item.path, canonical(M.directory))
  if
    not known
    or known.base ~= item.base
    or known.provider ~= item.provider
    or known.skill ~= item.skill
    or canonical(item.path) ~= item.path
  then
    return done(nil, "Invalid spirit path")
  end
  run(item.path, { "rev-parse", "--show-toplevel" }, function(out, err)
    if not out or canonical(vim.trim(out)) ~= item.path then
      return done(nil, err or "Worktree unavailable")
    end
    done(item)
  end)
end

function M.stats(item, done)
  M.verify(item, function(valid, why)
    if not valid then
      return done(nil, nil, why)
    end
    local args = {
      "diff",
      "--numstat",
      "-z",
      "--no-ext-diff",
      "--no-textconv",
      "--no-renames",
      item.base,
      "--",
    }
    run(item.path, args, function(out, err)
      if not out then
        return done(nil, nil, err)
      end
      run(item.path, { "ls-files", "--others", "--exclude-standard", "-z" }, function(extra, msg)
        if not extra then
          return done(nil, nil, msg)
        end
        done(out, extra)
      end)
    end)
  end)
end

function M.review(item, done)
  M.verify(item, function(valid, why)
    if not valid then
      return done(nil, why)
    end
    run(item.path, {
      "diff",
      "--no-ext-diff",
      "--no-textconv",
      "--no-color",
      "--stat",
      "--patch",
      item.base,
      "--",
    }, function(patch, err)
      if not patch then
        return done(nil, err)
      end
      run(item.path, { "ls-files", "--others", "--exclude-standard" }, function(extra, msg)
        if not extra then
          return done(nil, msg)
        end
        local lines = { "Base  " .. item.base, "" }
        if extra ~= "" then
          table.insert(lines, "Untracked files · names only")
          vim.list_extend(lines, vim.split(extra, "\n", { plain = true, trimempty = true }))
          table.insert(lines, "")
        end
        if patch == "" then
          table.insert(lines, "No tracked changes from the base commit.")
        else
          vim.list_extend(lines, vim.split(patch, "\n", { plain = true }))
        end
        done(lines)
      end)
    end)
  end)
end
-- Only remove an untouched, detached checkout at its original commit. Even ignored
-- files may contain local data. The caller also checks live buffers and asks first.
function M.remove(item, done)
  if canonical(item.root) == item.path then
    return done(nil, "Open Summons from another checkout to remove this one")
  end
  M.verify(item, function(valid, err)
    if not valid then
      return done(nil, err)
    end
    run(
      item.path,
      { "status", "--porcelain=v2", "--branch", "--ignored", "--untracked-files=all", "-z" },
      function(out, why)
        if not out then
          return done(nil, why)
        end
        local detached, base = false, false
        for line in out:gmatch("[^%z]+") do
          if line == "# branch.head (detached)" then
            detached = true
          elseif line == "# branch.oid " .. item.base then
            base = true
          else
            return done(
              nil,
              "Worktree has changes, untracked files, ignored files or a different revision. Kept intact."
            )
          end
        end
        if not (detached and base) then
          return done(nil, "Checkout no longer at the detached base")
        end
        run(item.root, { "worktree", "remove", item.path }, done)
      end
    )
  end)
end
return M
