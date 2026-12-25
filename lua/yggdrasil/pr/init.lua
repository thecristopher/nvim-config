-- PR helper: pick a source branch, a destination branch, and preview the
-- diff (Snacks pickers), then draft a title + description with the selected provider
-- (headless) following the repo's my-style guide, open it in an editable
-- buffer, and create/update the PR via `gh` with Ctrl-S.
-- Toggle: <leader>pp

local Snacks = require("snacks")
local actions = require("yggdrasil.pr.actions")

local M = {}

local MAX_DIFF = 8000

-- bufnr -> { base = "main", branch = "feature/x", pr = { number, url } or nil }
local drafts = {}

-- what the franchise says while drafting, see the pr.* keys in lua/yggdrasil/franchise/lines.lua
local function say(key, vars)
  return require("yggdrasil.franchise").line("pr." .. key, vars)
end

local function notify_err(msg)
  vim.notify(msg, vim.log.levels.ERROR, { title = say("title") })
end

local draft = require("yggdrasil.ui.draft")

local request = require("yggdrasil.git.request")
local function git(root, args)
  local result =
    coroutine.yield(vim.list_extend({ "git", "-C", root }, args), { text = true, timeout = 15000 })
  if result.code == 0 then
    return vim.trim(result.stdout or "")
  end
end

local function revision(root, ref)
  return git(root, { "rev-parse", "--verify", ref .. "^{commit}" })
end

local function unchanged(ctx)
  return revision(ctx.root, "refs/heads/" .. ctx.branch) == ctx.head
    and revision(ctx.root, ctx.base_ref) == ctx.base_sha
end

-- runs a command off the main loop and hands back its stdout, nil when it failed
local function output_of(root, cmd, cb)
  vim.system(
    cmd,
    { text = true, cwd = root },
    vim.schedule_wrap(function(res)
      cb(res.code == 0 and res.stdout or nil)
    end)
  )
end

local function commit_log(root, base_r, branch, cb)
  output_of(
    root,
    { "git", "log", "--reverse", "--format=- %s", base_r .. ".." .. branch },
    function(out)
      cb(vim.trim(out or ""))
    end
  )
end

local function diff_context(root, base_r, branch, cb)
  output_of(root, { "git", "diff", base_r .. "..." .. branch }, function(diff)
    if not diff or #diff <= MAX_DIFF then
      return cb(diff or "")
    end
    output_of(root, { "git", "diff", base_r .. "..." .. branch, "--stat" }, function(stat)
      cb(vim.trim(stat or "") .. "\n\n[diff too large to include in full; showing stat only]")
    end)
  end)
end

-- asks GitHub, the slow one of the three, whether this branch already has an open PR into base.
-- Matching on base too, since one release branch can have open PRs into staging and master at once.
local function existing_pr(root, branch, base, cb)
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
  output_of(root, cmd, function(out)
    local ok, decoded = pcall(vim.json.decode, out or "")
    if not ok or type(decoded) ~= "table" then
      return cb(nil, true)
    end
    cb(decoded[1], false)
  end)
end

-- ── Branch/preview pickers (Snacks) ─────────────────────────────────────────

local function local_branches(root)
  local out = git(root, {
    "for-each-ref",
    "--format=%(refname:short)%09%(subject)",
    "refs/heads",
  })
  if not out then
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
local function pick_branch(branches, title, default, cb, source)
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
    layout = { preset = "select" },
    on_change = function(_, item)
      if item then
        require("yggdrasil.cinema.route").compare(source or item.branch, source and item.branch)
      end
    end,
    on_close = require("yggdrasil.cinema.route").stop,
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
local function preview_diff(root, base_r, branch, base, cb)
  local Diff = require("snacks.picker.source.diff")

  Snacks.picker.pick({
    finder = function(_, ctx)
      return Diff.diff({
        cmd = "git",
        args = {
          "-c",
          "yggdrasil.quotepath=false",
          "--no-pager",
          "diff",
          "--no-color",
          "--no-ext-diff",
          "--diff-filter=u",
          base_r .. "..." .. branch,
        },
        cwd = root,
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

-- ── Provider draft (async, this is the slow step) ────────────────────────────

local provider = require("yggdrasil.git.provider")
local function draft_request(ctx, prompt, cb)
  provider.choose(ctx, "pr", function(selected)
    if not selected then
      return
    end
    -- the character speaks in the dialogue box, the bar keeps its own id so the editor's hint
    -- never replaces it
    require("yggdrasil.voice").say(
      "pr_drafting",
      require("yggdrasil.git").voice_vars(ctx.root, ctx.branch)
    )
    local task = require("yggdrasil.progress").start({
      id = "pr_helper:" .. ctx.root .. ":" .. ctx.branch,
      title = say("title"),
      message = say("drafting"),
    })
    provider.run(ctx, prompt, function(res)
      if res.code ~= 0 or vim.trim(res.stdout or "") == "" then
        task:fail(say("failed"))
      else
        task:done(say("ready"))
      end
      cb(res)
    end)
  end)
end

-- ── Editable draft buffer ────────────────────────────────────────────────────

local function open_editor(ctx, title, body, diff, prompt)
  local lines = { title, "" }
  vim.list_extend(lines, vim.split(body, "\n", { plain = true }))
  local buf = draft.open({
    kind = "PR",
    provider = ctx.provider,
    filetype = "markdown",
    title = ctx.pr and say("window_update", { number = ctx.pr.number }) or say("window_create"),
    label = vim.fs.basename(ctx.root) .. " · " .. ctx.branch .. " → " .. ctx.base,
    key = table.concat({ ctx.root, ctx.branch, ctx.base, ctx.head, ctx.base_sha }, "\n"),
    lines = lines,
    diff = diff,
    submit = M.submit,
    rewrite = function(current, instructions, done)
      local rewrite_prompt = prompt
        .. "\n\nCurrent draft:\n"
        .. current
        .. "\nRewrite instructions: "
        .. instructions
      draft_request(ctx, rewrite_prompt, function(res)
        if res.code ~= 0 or vim.trim(res.stdout or "") == "" then
          return done(nil)
        end
        local subject, description = actions.parse_draft(res.stdout)
        local output = { subject, "" }
        vim.list_extend(output, vim.split(description, "\n", { plain = true }))
        done(output)
      end)
    end,
    cleanup = function(b)
      drafts[b] = nil
    end,
  })
  if buf then
    drafts[buf] = ctx
    require("yggdrasil.cinema.sendoff").warm(ctx.root, ctx.branch)
  end
end

-- ── Submit: push if needed, then gh pr create/edit ──────────────────────────

-- runs a step without blocking the editor, so the progress bar keeps moving
local function step(root, cmd, on_ok, on_fail, task)
  if task and cmd[2] == "push" then
    table.insert(cmd, 3, "--progress")
  end
  vim.system(
    cmd,
    { text = true, cwd = root, stderr = task and task.stream.stderr or nil },
    vim.schedule_wrap(function(res)
      if res.code ~= 0 then
        return on_fail(
          vim.trim((task and task.stream.log or res.stderr or "") .. (res.stdout or ""))
        )
      end
      on_ok(vim.trim(res.stdout or ""))
    end)
  )
end

-- Compare the selected branch with its matching origin ref, even if another branch is checked out.
local function push_plan(ctx)
  local remote = "refs/remotes/origin/" .. ctx.branch
  local tip = revision(ctx.root, remote)
  if tip == ctx.head then
    return
  end
  if tip and not git(ctx.root, { "merge-base", "--is-ancestor", tip, ctx.head }) then
    return nil, "Origin is ahead or diverged. Fetch and reconcile before submitting."
  end
  local ahead = tip and git(ctx.root, { "rev-list", "--count", tip .. ".." .. ctx.head })
  if tip and not tonumber(ahead) then
    return nil, "Could not count unpushed commits."
  end
  return actions.push_plan(ctx.branch, tip ~= nil, tonumber(ahead) or 0)
end

-- the character's word on a new PR: what it solved when the draft said so, else the branch's boss
-- falling, else the PR itself. A boss with a voice says its last words first. Returns whether they
-- spoke and the banner the PR earns
local function celebrate(ctx, url, fought, open, opponent)
  local root = ctx.root
  local _, foe
  if root then
    _, foe = require("yggdrasil.branch_fight").pr_opened(root, ctx.branch, fought)
  end
  foe = foe or (fought and opponent or nil)
  local plan, banner = require("yggdrasil.deed").plan(ctx.deed or {}, ctx.branch)
  if not plan and foe then
    plan = { moment = "boss_felled", vars = { boss = foe } }
  end
  plan = plan or { moment = "pr_opened", vars = { number = url:match("/pull/(%d+)") or "" } }
  local vars = require("yggdrasil.git").voice_vars(root, ctx.branch)
  plan.vars = vim.tbl_extend("force", plan.vars or {}, vars)
  local spoke, waiting = require("yggdrasil.pr.victory").say(plan, vars, foe, url, open)
  return spoke, banner, waiting
end

-- what waits for the scene to end: the character's word, the page in the browser, which would take
-- the focus from it, and the banner when no scene played
local function arrived(ctx, title, url, played, fought, opponent)
  -- only a new PR is worth a word from the character, an update keeps the great banner
  local function open()
    local page = actions.pr_url(url)
    if page then
      pcall(vim.ui.open, page)
    end
  end
  local spoke, banner, waiting = false, "great", false
  if not ctx.pr then
    spoke, banner, waiting = celebrate(ctx, url, fought, open, opponent)
  end
  if played then
    require("yggdrasil.runes").after_banner(banner, { merchant = false })
  else
    -- when the character says it out loud the banner keeps quiet, so the two never talk over each
    -- other, and the merchant waits for another milestone instead of greeting over the PR
    require("yggdrasil.banner").show(
      banner,
      { subtitle = title, sound = not spoke, merchant = false }
    )
  end
  if not waiting then
    open()
  end
end

local function published(buf, ctx, title, url)
  require("yggdrasil.campaign").git_event(ctx, "published", url)
  require("yggdrasil.engine").emit(
    "Published",
    { root = ctx.root, branch = ctx.branch, head = ctx.head, url = actions.pr_url(url) }
  )
  local number = ctx.pr and ctx.pr.number or url:match("/pull/(%d+)") or ""
  local sendoff = require("yggdrasil.cinema.sendoff")
  -- a new PR fells its branch's boss or gets its world's whole scene, an update crosses as fast as a commit
  local play = ctx.pr and sendoff.crossing or sendoff.premiere
  local foe = require("yggdrasil.branch_fight").foe(ctx.root, ctx.branch)
  play(buf, {
    foe = foe,
    banner = "great",
    subtitle = ctx.pr and ("#" .. number .. " · " .. title) or title,
    caption = say("scene", { number = number, branch = ctx.branch, base = ctx.base }),
    on_covered = function()
      draft.finish(buf)
    end,
    on_done = function(played, fought)
      arrived(ctx, title, url, played, fought, foe and foe.boss)
    end,
    settles = true,
  })
  -- a new PR gives the branch threads to follow, GitHub needs a moment to list it
  require("yggdrasil.threads").refresh(ctx.root, 5000)
  if ctx.pr then
    return say("updated", { number = ctx.pr.number, url = url })
  end
  return say("created", { url = url })
end

local function failed(buf, task, msg)
  if vim.api.nvim_buf_is_valid(buf) then
    vim.bo[buf].modifiable = true
  end
  task:fail(msg)
end

local function publish(buf, ctx, title, body, task)
  task:update("Verifying " .. ctx.branch .. " against " .. ctx.base)
  request(unchanged, ctx, function(valid)
    if not valid then
      return failed(buf, task, "Branch changed. Reopen the PR draft.")
    end
    task:update(ctx.pr and say("updating", { number = ctx.pr.number }) or say("creating"))
    local tmp = vim.fn.tempname()
    vim.fn.writefile(vim.split(body, "\n", { plain = true }), tmp)
    step(ctx.root, actions.gh_command(ctx, title, tmp), function(out)
      vim.fn.delete(tmp)
      local url = ctx.pr and ctx.pr.url or out
      task:done(published(buf, ctx, title, url))
    end, function(err)
      vim.fn.delete(tmp)
      failed(buf, task, ("gh pr %s failed:\n%s"):format(ctx.pr and "edit" or "create", err))
      require("yggdrasil.banner").show("died", { subtitle = say("lost") })
    end)
  end)
end

function M.submit(buf)
  local ctx = drafts[buf]
  if not ctx or not vim.bo[buf].modifiable then
    return
  end

  local title, body = actions.read_draft(vim.api.nvim_buf_get_lines(buf, 0, -1, false))
  if title == "" then
    notify_err("PR title can't be empty.")
    return
  end

  vim.bo[buf].modifiable = false
  request(
    function()
      if not unchanged(ctx) then
        return nil, "Branch changed. Reopen the PR draft."
      end
      local push, question = push_plan(ctx)
      if not push and question then
        return nil, question
      end
      return { push = push, question = question }
    end,
    ctx,
    function(plan, problem)
      if not vim.api.nvim_buf_is_valid(buf) or drafts[buf] ~= ctx then
        return
      end
      vim.bo[buf].modifiable = true
      if not plan then
        return notify_err(problem or "Could not verify branches.")
      end
      local push = plan.push
      if push and vim.fn.confirm(plan.question or "Push?", "&Yes\n&Cancel", 2) ~= 1 then
        return
      end
      vim.bo[buf].modifiable = false
      local task = require("yggdrasil.progress").start({
        id = "pr_helper:" .. ctx.root .. ":" .. ctx.branch,
        title = say("title"),
        message = push and say("pushing", { branch = ctx.branch }) or say("talking"),
      })
      if not push then
        return publish(buf, ctx, title, body, task)
      end
      step(ctx.root, push, function()
        publish(buf, ctx, title, body, task)
      end, function(err)
        failed(buf, task, "git push failed:\n" .. err)
      end, task)
    end
  )
end

-- Builds the draft prompt and fires the draft request.
local function do_draft(ctx, log, diff, vibe, stat, context)
  local branch, base = ctx.branch, ctx.base
  local prompt = actions.prompt({
    branch = branch,
    base = base,
    style = require("yggdrasil.style").prompt_lines(),
    vibe = vibe,
    log = log,
    diff = diff,
  })

  prompt = prompt .. context
  draft_request(ctx, prompt, function(res)
    if res.code ~= 0 or not res.stdout or vim.trim(res.stdout) == "" then
      notify_err("Could not draft a description: " .. vim.trim(res.stderr or "unknown error"))
      return
    end
    local title, body, deed = actions.parse_draft(res.stdout)
    deed.stat = stat
    ctx.deed = deed
    open_editor(ctx, title, body, diff, prompt)
  end)
end

-- Runs once source + destination are both chosen: prepares context, shows the
-- diff preview, asks for an optional vibe, then hands off to do_draft.
local function ask_vibe_and_draft(ctx, log, diff, direct)
  local root, branch, base, base_r = ctx.root, ctx.branch, ctx.base, ctx.base_ref
  local function write_draft()
    require("yggdrasil.campaign").draft(ctx, "pr", function(vibe, context)
      if vibe == nil then
        return
      end
      -- how big the change is, for the banner it earns once published
      output_of(root, { "git", "diff", "--shortstat", base_r .. "..." .. branch }, function(stat)
        do_draft(ctx, log, diff, vim.trim(vibe), stat, context)
      end)
    end)
  end
  -- the draft shows the same diff on Ctrl-D
  if direct then
    return write_draft()
  end
  preview_diff(root, base_r, branch, base, write_draft)
end

local function proceed(root, branch, base, quest, direct)
  request(
    function()
      local remote = "refs/remotes/origin/" .. base
      local base_r = revision(root, remote) and remote or "refs/heads/" .. base
      local ctx = {
        root = root,
        branch = branch,
        base = base,
        quest = quest,
        base_ref = base_r,
        head = revision(root, "refs/heads/" .. branch),
        base_sha = revision(root, base_r),
      }
      return ctx
    end,
    root,
    function(ctx)
      if not ctx or not ctx.head or not ctx.base_sha then
        return notify_err("Cannot resolve both branches.")
      end
      local task = require("yggdrasil.progress").start({
        id = "pr_helper:" .. ctx.root .. ":" .. ctx.branch,
        title = say("title"),
        message = say("commits"),
        fraction = 0,
      })
      commit_log(root, ctx.base_ref, branch, function(log)
        if log == "" then
          return task:fail(("No commits ahead of '%s'."):format(base))
        end
        task:update(say("diff"), 1 / 3)
        diff_context(root, ctx.base_ref, branch, function(diff)
          task:update(say("github"), 2 / 3)
          existing_pr(root, branch, base, function(pr, err)
            if err then
              return task:fail("Could not check for an existing PR.")
            end
            ctx.pr = pr
            task:update(nil, 1)
            task:done(say("context"))
            ask_vibe_and_draft(ctx, log, diff, direct)
          end)
        end)
      end)
    end
  )
end

-- ── Entry point ──────────────────────────────────────────────────────────────

--- Drafts a PR.
---@param opts? { direct?: boolean } direct goes from this branch to its base without asking
function M.open(opts)
  local root = require("yggdrasil.git").repo()
  local quest = require("yggdrasil.campaign").capture(root)
  if vim.fn.executable("gh") == 0 then
    return notify_err("gh CLI not found.")
  end
  request(
    function()
      local branch = git(root, { "symbolic-ref", "--short", "HEAD" })
      if not branch then
        return
      end
      local base = require("yggdrasil.git").default_branch(function(args)
        return git(root, args)
      end)
      return { branch = branch, base = base, branches = local_branches(root) }
    end,
    root,
    function(info)
      if not info then
        return notify_err("Not on a local Git branch.")
      end
      local default_base = info.base
      if not default_base then
        return notify_err(
          "Couldn't determine the base branch (no origin/staging, origin/main, origin/master, or origin/HEAD). Set one with: git config pr-helper.base <branch>"
        )
      end
      local branch = info.branch
      if root == require("yggdrasil.git").repo() then
        require("yggdrasil.cinema.route").show(3, branch)
      end
      local function choose()
        pick_branch(info.branches, "PR: source branch", branch, function(source)
          require("yggdrasil.cinema.route").show(3, source, default_base)
          pick_branch(info.branches, "PR: destination branch", default_base, function(destination)
            if source == destination then
              return notify_err(("Source and destination can't both be '%s'."):format(source))
            end
            proceed(root, source, destination, quest)
          end, source)
        end)
      end
      if opts and opts.direct and branch ~= default_base then
        return proceed(root, branch, default_base, quest, true)
      end
      if branch == default_base or not quest or quest.branch ~= branch then
        return choose()
      end
      vim.ui.select(
        { branch .. " → " .. default_base, "Choose branches" },
        { prompt = "Preview PR" },
        function(_, i)
          if i == 1 then
            proceed(root, branch, default_base, quest)
          elseif i == 2 then
            choose()
          end
        end
      )
    end
  )
end

return M
