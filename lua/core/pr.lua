-- PR helper: pick a source branch, a destination branch, and preview the
-- diff (Snacks pickers), then draft a title + description with Claude Code
-- (headless) following the repo's my-style guide, open it in an editable
-- buffer, and create/update the PR via `gh` on :w.
-- Toggle: <leader>pp

local Snacks = require("snacks")

local M = {}

local MAX_DIFF = 8000

-- bufnr -> { base = "main", branch = "feature/x", pr = { number, url } or nil }
local drafts = {}

-- what the franchise says while drafting, see the pr.* keys in lua/core/franchise/lines.lua
local function say(key, vars)
  return require("core.franchise").line("pr." .. key, vars)
end

local function notify_err(msg)
  vim.notify(msg, vim.log.levels.ERROR, { title = say("title") })
end

local function notify_info(msg)
  vim.notify(msg, vim.log.levels.INFO, { title = say("title"), id = "pr_helper" })
end

-- ── git/gh plumbing (synchronous: quick, local, one shot user action) ──

local function git_ok(args)
  vim.fn.system(vim.list_extend({ "git" }, args))
  return vim.v.shell_error == 0
end

local function current_branch()
  local out = vim.fn.system({ "git", "rev-parse", "--abbrev-ref", "HEAD" })
  if vim.v.shell_error ~= 0 then
    return nil
  end
  return vim.trim(out)
end

-- Prefer origin/<base> for comparisons; fall back to the local branch.
local function base_ref(base)
  if git_ok({ "show-ref", "--verify", "--quiet", "refs/remotes/origin/" .. base }) then
    return "origin/" .. base
  end
  return base
end

local function has_upstream()
  vim.fn.system({ "git", "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}" })
  return vim.v.shell_error == 0
end

local function unpushed_count()
  local out = vim.fn.system({ "git", "rev-list", "@{u}..HEAD", "--count" })
  if vim.v.shell_error ~= 0 then
    return 0
  end
  return tonumber(vim.trim(out)) or 0
end

-- runs a command off the main loop and hands back its stdout, nil when it failed
local function output_of(cmd, cb)
  vim.system(
    cmd,
    { text = true },
    vim.schedule_wrap(function(res)
      cb(res.code == 0 and res.stdout or nil)
    end)
  )
end

local function commit_log(base_r, branch, cb)
  output_of({ "git", "log", "--reverse", "--format=- %s", base_r .. ".." .. branch }, function(out)
    cb(vim.trim(out or ""))
  end)
end

local function diff_context(base_r, branch, cb)
  output_of({ "git", "diff", base_r .. "..." .. branch }, function(diff)
    if not diff or #diff <= MAX_DIFF then
      return cb(diff or "")
    end
    output_of({ "git", "diff", base_r .. "..." .. branch, "--stat" }, function(stat)
      cb(vim.trim(stat or "") .. "\n\n[diff too large to include in full; showing stat only]")
    end)
  end)
end

-- asks GitHub, the slow one of the three, whether this branch already has an open PR into base.
-- Matching on base too, since one release branch can have open PRs into staging and master at once.
local function existing_pr(branch, base, cb)
  local cmd = {
    "gh",
    "pr",
    "list",
    "--head",
    branch,
    "--base",
    base,
    "--state",
    "open",
    "--json",
    "number,url",
    "--limit",
    "1",
  }
  output_of(cmd, function(out)
    local ok, decoded = pcall(vim.json.decode, out or "")
    cb(ok and type(decoded) == "table" and decoded[1] or nil)
  end)
end

-- ── Branch/preview pickers (Snacks) ─────────────────────────────────────────

local function local_branches()
  local out =
    vim.fn.system({ "git", "for-each-ref", "--format=%(refname:short)%09%(subject)", "refs/heads" })
  if vim.v.shell_error ~= 0 then
    return {}
  end
  local list = {}
  for line in vim.gsplit(vim.trim(out), "\n", { plain = true }) do
    local name, subject = line:match("^(.-)\t(.*)$")
    if name then
      list[#list + 1] = { name = name, subject = subject }
    end
  end
  return list
end

-- Local-branch picker with `default` sorted to the top (so `<CR>` on open
-- reproduces it). Built from a static item list rather than Snacks'
-- `git_branches` finder + a prefilled fuzzy `pattern`: that combination races
-- the async matcher against the list cursor, the cursor stays pinned to
-- whichever item loaded first instead of following the pattern's top match,
-- so `<CR>` can silently confirm the wrong branch. A static, pre-sorted list
-- has no matcher re-sort to race against.
local function pick_branch(title, default, cb)
  local branches = local_branches()
  if #branches == 0 then
    return notify_err("No local branches found.")
  end
  local items = {}
  local function add(b)
    items[#items + 1] = {
      text = b.subject ~= "" and (b.name .. "  " .. b.subject) or b.name,
      branch = b.name,
    }
  end
  for _, b in ipairs(branches) do
    if b.name == default then
      add(b)
    end
  end
  for _, b in ipairs(branches) do
    if b.name ~= default then
      add(b)
    end
  end

  Snacks.picker.pick({
    title = title,
    items = items,
    format = "text",
    confirm = function(picker, item)
      picker:close()
      if not item then
        notify_err("No branch selected.")
        return
      end
      -- the closing picker drops insert mode on its way out, so open the next prompt after it is gone
      vim.schedule(function()
        cb(item.branch)
      end)
    end,
  })
end

-- Custom base...branch diff, reusing Snacks' diff-picker rendering (file list
-- with A/M/D/R markers + full diff pane) since the built-in `git_diff` picker
-- only ever diffs against HEAD, not two arbitrary branches.
local function preview_diff(base_r, branch, base, cb)
  local Diff = require("snacks.picker.source.diff")
  local cwd = vim.uv.cwd()
  Snacks.picker.pick({
    finder = function(_, ctx)
      return Diff.diff({
        cmd = "git",
        args = {
          "-c",
          "core.quotepath=false",
          "--no-pager",
          "diff",
          "--no-color",
          "--no-ext-diff",
          "--diff-filter=u",
          base_r .. "..." .. branch,
        },
        cwd = cwd,
      }, ctx)
    end,
    format = "git_status",
    preview = "diff",
    title = ("PR Preview: %s -> %s"):format(branch, base),
    confirm = function(picker)
      picker:close()
      vim.schedule(cb)
    end,
  })
end

-- ── Claude draft (async, this is the slow step) ────────────────────────────

local function draft_via_claude(prompt, cb)
  -- the character speaks in the dialogue box, the bar keeps its own id so the editor's hint
  -- never replaces it
  require("core.voice").say("pr_drafting")
  local task = require("core.progress").start({
    id = "pr_helper_draft",
    title = say("title"),
    message = say("drafting"),
  })
  require("core.claude").run(prompt, function(res)
    if res.code ~= 0 or vim.trim(res.stdout or "") == "" then
      task:fail(say("failed"))
    else
      task:done(say("ready"))
    end
    cb(res)
  end)
end

local function parse_draft(text)
  local title, body = text:match("TITLE:%s*(.-)\n===\n?(.*)")
  if not title then
    title, body = text:match("^(.-)\n(.*)")
  end
  return vim.trim(title or text), vim.trim(body or "")
end

-- ── Editable draft buffer ────────────────────────────────────────────────────

local function open_editor(base, branch, pr, title, body)
  local buf = vim.api.nvim_create_buf(false, false)
  vim.bo[buf].buftype = "acwrite"
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_name(buf, ("PR Draft: %s -> %s"):format(branch, base))

  local lines = { title, "" }
  vim.list_extend(lines, vim.split(body, "\n", { plain = true }))
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modified = false

  drafts[buf] = { base = base, branch = branch, pr = pr }

  local width, height = math.floor(vim.o.columns * 0.7), math.floor(vim.o.lines * 0.7)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    border = require("core.skin").border(),
    title = " " .. require("core.skin").title(
      pr and say("window_update", { number = pr.number }) or say("window_create")
    ) .. " ",
    title_pos = "center",
  })
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
  vim.api.nvim_win_set_cursor(win, { 1, 0 })

  vim.api.nvim_create_autocmd("BufWriteCmd", {
    buffer = buf,
    callback = function()
      M.submit(buf)
    end,
  })

  notify_info(
    ("Edit the draft, then :w to %s. :q! discards it."):format(
      pr and ("update PR #" .. pr.number) or "create the PR"
    )
  )
end

-- ── Submit: push if needed, then gh pr create/edit ──────────────────────────

-- runs a step without blocking the editor, so the progress bar keeps moving
local function step(cmd, on_ok, on_fail)
  vim.system(
    cmd,
    { text = true },
    vim.schedule_wrap(function(res)
      if res.code ~= 0 then
        return on_fail(vim.trim((res.stderr or "") .. (res.stdout or "")))
      end
      on_ok(vim.trim(res.stdout or ""))
    end)
  )
end

-- the push this branch needs before GitHub can see it, nil when it is already there
local function push_plan(branch)
  if not has_upstream() then
    local asked = ("Branch '%s' has no upstream. Push to origin now?"):format(branch)
    return { "git", "push", "-u", "origin", branch }, asked
  end
  local ahead = unpushed_count()
  if ahead == 0 then
    return nil
  end
  return { "git", "push" },
    ("Push %d unpushed commit(s) on '%s' to origin now?"):format(ahead, branch)
end

local function gh_command(ctx, title, body_file)
  if ctx.pr then
    return {
      "gh",
      "pr",
      "edit",
      tostring(ctx.pr.number),
      "--title",
      title,
      "--body-file",
      body_file,
    }
  end
  return {
    "gh",
    "pr",
    "create",
    "--title",
    title,
    "--body-file",
    body_file,
    "--base",
    ctx.base,
    "--head",
    ctx.branch,
  }
end

local function published(buf, ctx, title, url)
  vim.bo[buf].modified = false
  -- only a new PR is worth a word from the character, and when it fells the branch's boss the
  -- character speaks to the boss instead
  local spoke = false
  if not ctx.pr then
    local root = require("core.repos").root()
    local boss = root and require("core.branch_fight").pr_opened(root, ctx.branch)
    if boss then
      spoke = require("core.voice").say("boss_felled", { boss = boss })
    else
      spoke = require("core.voice").say("pr_opened", { number = url:match("/pull/(%d+)") or "" })
    end
  end
  -- when the character says it out loud the banner keeps quiet, so the two never talk over each
  -- other, and the merchant waits for another milestone instead of greeting over the PR
  require("core.banner").show("great", { subtitle = title, sound = not spoke, merchant = false })
  -- a new PR gives the branch threads to follow, GitHub needs a moment to list it
  require("core.threads").refresh(nil, 5000)
  vim.schedule(function()
    pcall(vim.api.nvim_win_close, 0, true)
    pcall(vim.api.nvim_buf_delete, buf, { force = true })
  end)
  if ctx.pr then
    return say("updated", { number = ctx.pr.number, url = url })
  end
  return say("created", { url = url })
end

local function publish(buf, ctx, title, body, task)
  task:update(ctx.pr and say("updating", { number = ctx.pr.number }) or say("creating"))
  local tmp = vim.fn.tempname()
  vim.fn.writefile(vim.split(body, "\n", { plain = true }), tmp)
  step(gh_command(ctx, title, tmp), function(out)
    vim.fn.delete(tmp)
    task:done(published(buf, ctx, title, ctx.pr and ctx.pr.url or out))
  end, function(err)
    vim.fn.delete(tmp)
    task:fail(("gh pr %s failed:\n%s"):format(ctx.pr and "edit" or "create", err))
    require("core.banner").show("died", { subtitle = say("lost") })
  end)
end

function M.submit(buf)
  local ctx = drafts[buf]
  if not ctx then
    return
  end

  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local title = vim.trim(lines[1] or "")
  if title == "" then
    notify_err("PR title can't be empty.")
    return
  end
  local body = vim.trim(table.concat(vim.list_slice(lines, 3), "\n"))

  local push, question = push_plan(ctx.branch)
  if push and vim.fn.confirm(question, "&Yes\n&Cancel", 1) ~= 1 then
    return
  end
  local task = require("core.progress").start({
    id = "pr_helper",
    title = say("title"),
    message = push and say("pushing", { branch = ctx.branch }) or say("talking"),
  })
  if not push then
    return publish(buf, ctx, title, body, task)
  end
  step(push, function()
    publish(buf, ctx, title, body, task)
  end, function(err)
    task:fail("git push failed:\n" .. err)
  end)
end

-- Builds the Claude prompt and fires the draft request.
local function do_draft(branch, base, log, diff, pr, vibe)
  local vibe_line = vibe ~= ""
      and ('The user set the vibe: "' .. vibe .. '". Let that color the tone of the opener.')
    or "No specific vibe. Follow the style guide naturally."

  local lines = {
    ("Draft a GitHub pull request for merging branch `%s` into `%s`."):format(branch, base),
    "Use the commit log and diff below for context.",
    "",
  }
  vim.list_extend(lines, require("core.style").prompt_lines())
  vim.list_extend(lines, {
    "",
    vibe_line,
    "",
    "Commits (oldest first):",
    log,
    "",
    "Diff:",
    diff,
    "",
    "Respond with EXACTLY this format and nothing else (no code fences, no preamble):",
    ("TITLE: [%s] <short description of the work, no trailing period, under 72 chars>"):format(
      branch
    ),
    "===",
    "<1 to 2 casual sentences about what this PR does and why>",
    "",
    "## What changed",
    "- <specific thing that was done>",
    "- <specific thing that was done>",
  })
  local prompt = table.concat(lines, "\n")

  draft_via_claude(prompt, function(res)
    if res.code ~= 0 or not res.stdout or vim.trim(res.stdout) == "" then
      notify_err(
        "Claude failed to draft a description: " .. vim.trim(res.stderr or "unknown error")
      )
      return
    end
    local title, body = parse_draft(res.stdout)
    open_editor(base, branch, pr, title, body)
  end)
end

-- Runs once source + destination are both chosen: prepares context, shows the
-- diff preview, asks for an optional vibe, then hands off to do_draft.
local function ask_vibe_and_draft(branch, base, base_r, log, diff, pr)
  preview_diff(base_r, branch, base, function()
    vim.ui.input({ prompt = "Vibe? (optional, Enter to skip): " }, function(vibe)
      if vibe == nil then
        return
      end
      do_draft(branch, base, log, diff, pr, vim.trim(vibe))
    end)
  end)
end

local function proceed(branch, base)
  local base_r = base_ref(base)
  local task = require("core.progress").start({
    id = "pr_helper",
    title = say("title"),
    message = say("commits"),
    fraction = 0,
  })
  commit_log(base_r, branch, function(log)
    if log == "" then
      return task:fail(("No commits ahead of '%s'."):format(base))
    end
    task:update(say("diff"), 1 / 3)
    diff_context(base_r, branch, function(diff)
      task:update(say("github"), 2 / 3)
      existing_pr(branch, base, function(pr)
        task:update(nil, 1)
        task:done(say("context"))
        ask_vibe_and_draft(branch, base, base_r, log, diff, pr)
      end)
    end)
  end)
end

-- ── Entry point ──────────────────────────────────────────────────────────────

function M.open()
  if not git_ok({ "rev-parse", "--is-inside-work-tree" }) then
    return notify_err("Not inside a git repository.")
  end
  if vim.fn.executable("gh") == 0 then
    return notify_err("gh CLI not found. Install with: brew install gh && gh auth login")
  end

  local default_base = require("core.git").default_branch()
  if not default_base then
    return notify_err(
      "Couldn't determine the base branch (no origin/staging, origin/main, origin/master, or origin/HEAD). Set one with: git config pr-helper.base <branch>"
    )
  end
  local branch = current_branch()
  if not branch or branch == "HEAD" then
    return notify_err("Not on a branch (detached HEAD).")
  end

  pick_branch("PR: source branch", branch, function(source)
    pick_branch("PR: destination branch", default_base, function(destination)
      if source == destination then
        return notify_err(("Source and destination can't both be '%s'."):format(source))
      end
      proceed(source, destination)
    end)
  end)
end

return M
