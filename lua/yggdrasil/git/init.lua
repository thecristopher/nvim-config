-- Quick git shortcuts: new branch, pull, push, sync with the base branch, stash and undo.
-- Network commands run in the background so the editor never freezes on a slow remote.
local actions = require("yggdrasil.git.actions")

local M = {}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Git", id = "yggdrasil_git" })
end

---The repo the keys act on: the one the buffer belongs to, so a file opened from another repo
---commits, pushes and stashes there instead of in nvim's cwd.
---@return string
function M.repo()
  return vim.fs.root(0, ".git") or require("yggdrasil.repos").root() or vim.fn.getcwd()
end

--- Keep voice variables tied to the action even if another repo gains focus.
function M.voice_vars(root, branch)
  local vars = require("yggdrasil.voice.actions").context(
    os.date("*t") --[[@as osdate]],
    vim.fs.basename(root)
  )
  return { repo = vars.repo, branch = branch }
end

local function git(args, root)
  return vim.list_extend({ "git", "-C", root or M.repo() }, args)
end

local function git_ok(args)
  vim.fn.system(git(args))
  return vim.v.shell_error == 0
end

local function git_out(args, root)
  local out = vim.fn.system(git(args, root))
  if vim.v.shell_error ~= 0 then
    return nil
  end
  return vim.trim(out)
end

local function last_line(text)
  local lines = vim.split(vim.trim(text or ""), "\n", { plain = true })
  return lines[#lines] or ""
end

---Runs git in the background and calls on_ok with stdout when it succeeds.
---@param args string[] git arguments
---@param on_ok fun(stdout: string)
---@param task? YggProgress the progress bar that reports the failure, a plain notification otherwise
---@param root? string
local function run(args, on_ok, task, root)
  local command = git(args, root)
  if task and vim.tbl_contains({ "push", "pull", "fetch", "checkout" }, args[1]) then
    table.insert(command, 5, "--progress")
  end
  vim.system(
    command,
    { text = true, stderr = task and task.stream.stderr or nil },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        local output = vim.trim(
          (task and task.stream.log or result.stderr or "") .. "\n" .. (result.stdout or "")
        )
        local message = "git " .. args[1] .. " failed:\n" .. output
        if task then
          return task:fail(message)
        end
        return notify(message, vim.log.levels.ERROR)
      end
      on_ok(result.stdout or "")
    end)
  )
end

-- the network can take a while, so these steps show the moving bar until git answers
local function sound(event)
  require("yggdrasil.sound").play(event)
end

local function progress(message)
  return require("yggdrasil.progress").start({
    id = "yggdrasil_git",
    title = "Git",
    root = M.repo(),
    message = message,
  })
end

local function in_repo()
  if git_ok({ "rev-parse", "--is-inside-work-tree" }) then
    return true
  end
  notify("Not inside a git repository.", vim.log.levels.WARN)
  return false
end

---Name of the checked out branch.
---@return string|nil
function M.current_branch(root)
  return git_out({ "rev-parse", "--abbrev-ref", "HEAD" }, root)
end

---Tells whether the current branch already tracks a remote branch.
---@return boolean
function M.has_upstream()
  return git_ok({ "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" })
end

-- `staging` goes before main/master since most of these repos merge feature work there first
local BASE_CANDIDATES = { "staging", "main", "master" }

---Branch that feature work merges into. `git config pr-helper.base <branch>` wins over everything.
---@return string|nil
function M.default_branch(reader)
  local read = reader or git_out
  local configured = read({ "config", "--get", "pr-helper.base" })
  if configured and configured ~= "" then
    return configured
  end

  for _, name in ipairs(BASE_CANDIDATES) do
    if read({ "show-ref", "--verify", "--quiet", "refs/remotes/origin/" .. name }) then
      return name
    end
  end

  local head = read({ "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
  return head and head:gsub("^origin/", "") or nil
end

---Stages every change related to the code: tracked edits, deletions and new files,
---leaving untracked secrets and noise (.env, logs, swap files) out.
---@param root string|nil the repo, M.repo() when nil
---@return string[]|nil staged nil when git add failed
---@return string[] skipped
function M.stage_related(root)
  root = root or M.repo()
  -- vim.system keeps the NUL separators that vim.fn.system would mangle
  local status = vim
    .system(git({ "status", "--porcelain=v1", "-z", "--untracked-files=all" }, root), { text = true })
    :wait(10000)
  if status.code ~= 0 then
    return nil, {}
  end

  local stage, skipped = actions.related(actions.parse_status(status.stdout))
  if #stage == 0 then
    return stage, skipped
  end
  vim.fn.system(git(vim.list_extend({ "add", "-A", "--" }, stage), root))
  if vim.v.shell_error ~= 0 then
    return nil, skipped
  end
  return stage, skipped
end

---Stages related changes and reports what was left out.
function M.stage()
  if not in_repo() then
    return
  end
  local staged, skipped = M.stage_related()
  if not staged then
    return notify("git add failed.", vim.log.levels.ERROR)
  end
  local msg = ("Staged %d file(s)."):format(#staged)
  if #skipped > 0 then
    msg = msg .. "\nLeft out: " .. table.concat(skipped, ", ")
  end
  sound("files")
  notify(msg)
end

local function create_branch(prefix, root)
  vim.ui.input({ prompt = "Branch name: " }, function(name)
    if not name then
      return
    end
    local branch = actions.branch_name(prefix, name)
    if not branch then
      return notify("Branch name is empty.", vim.log.levels.WARN)
    end
    run({ "switch", "-c", branch }, function()
      sound("branch")
      notify("Switched to new branch " .. branch)
    end, nil, root)
  end)
end

---Asks for a prefix and a name, then creates and switches to the branch.
function M.new_branch()
  if not in_repo() then
    return
  end
  local root = M.repo()
  vim.ui.select(actions.PREFIXES, { prompt = "Branch type" }, function(prefix)
    if prefix then
      create_branch(prefix, root)
    end
  end)
end

---Pulls the current branch from its upstream.
function M.pull()
  if not in_repo() then
    return
  end
  local task = progress("Pulling…")
  run({ "pull" }, function(out)
    task:done("Pulled: " .. last_line(out))
    sound("pulled")
  end, task)
end

---Pushes the current branch, setting the upstream on the first push. Never forces.
function M.push()
  if not in_repo() then
    return
  end
  local branch = M.current_branch() or "HEAD"
  local task = progress("Pushing " .. branch .. "…")
  local root = M.repo()
  run(actions.push_args(M.has_upstream()), function()
    task:done("Pushed " .. branch)
    sound("pushed")
    require("yggdrasil.voice").say("pushed", M.voice_vars(root, branch))
    require("yggdrasil.combat").pickup("origin/" .. branch)
    require("yggdrasil.ci").soon()
    require("yggdrasil.branch_fight").check(root)
    -- a push can outdate threads or answer them, GitHub needs a moment to catch up
    require("yggdrasil.threads").refresh(root, 8000)
  end, task)
end

---Fetches the base branch and merges it into the current one.
function M.sync()
  if not in_repo() then
    return
  end
  local base = M.default_branch()
  if not base then
    return notify("Could not find a base branch.", vim.log.levels.WARN)
  end
  local root, branch = M.repo(), M.current_branch()
  if not branch or branch == "HEAD" then
    return notify("Select a branch first.", vim.log.levels.WARN)
  end
  local task = progress("Bringing in origin/" .. base .. "…")
  run({ "fetch", "origin", base }, function()
    if M.current_branch(root) ~= branch then
      return task:fail("Branch changed while waiting for Git.")
    end
    task:update("Merging origin/" .. base .. "…")
    run({ "merge", "--no-edit", "origin/" .. base }, function(out)
      task:done("Merged origin/" .. base .. ": " .. last_line(out))
      sound("pulled")
    end, task, root)
  end, task, root)
end

---Switches to the base branch and pulls it.
function M.home()
  if not in_repo() then
    return
  end
  local base = M.default_branch()
  if not base then
    return notify("Could not find a base branch.", vim.log.levels.WARN)
  end
  local root = M.repo()
  local task = progress("Switching to " .. base .. "…")
  run({ "switch", base }, function()
    if M.current_branch(root) ~= base then
      return task:fail("Branch changed while waiting for Git.")
    end
    task:update("Pulling " .. base .. "…")
    run({ "pull" }, function(out)
      task:done("On " .. base .. ": " .. last_line(out))
      sound("pulled")
    end, task, root)
  end, task, root)
end

---Stashes every change, untracked files included.
function M.stash()
  if not in_repo() then
    return
  end
  run({ "stash", "push", "--include-untracked" }, function(out)
    sound("stash")
    notify(last_line(out))
  end)
end

---Brings back the latest stash.
function M.stash_pop()
  if not in_repo() then
    return
  end
  run({ "stash", "pop" }, function()
    sound("unstash")
    notify("Stash restored.")
  end)
end

---Switches branch carrying the sessions along: the files open on this branch are saved, and the
---ones saved on the branch you arrive at come back. Without a saved session the files stay open.
---@param branch string
function M.checkout(branch)
  if not in_repo() then
    return
  end
  local repos = require("yggdrasil.repos")
  local root = M.repo()
  repos.save_branch_session()
  require("yggdrasil.fog").roll(branch, {
    on_covered = function()
      run(actions.checkout_args(branch), function()
        vim.cmd("silent! checktime")
        if M.repo() ~= root then
          return
        end
        if not repos.restore_branch_session() then
          notify("On " .. M.current_branch())
        end
      end, nil, root)
    end,
  })
end

local function head_is_pushed()
  return M.has_upstream() and git_ok({ "merge-base", "--is-ancestor", "HEAD", "@{u}" })
end

---Undoes the last commit and keeps its changes staged. Refuses once the commit is pushed.
function M.undo_commit()
  if not in_repo() then
    return
  end
  if head_is_pushed() then
    return notify("Last commit is already pushed, not rewriting it.", vim.log.levels.WARN)
  end
  local subject = git_out({ "log", "-1", "--format=%s" }) or ""
  if
    vim.fn.confirm('Undo commit "' .. subject .. '"? Changes stay staged.', "&Yes\n&Cancel", 2) ~= 1
  then
    return
  end
  run({ "reset", "--soft", "HEAD~1" }, function()
    sound("undo")
    notify("Undid: " .. subject)
  end)
end

return M
