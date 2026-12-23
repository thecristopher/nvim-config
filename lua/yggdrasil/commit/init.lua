-- Draft from the staged diff or preview related changes with a private index.
local draft = require("yggdrasil.ui.draft")
local index = require("yggdrasil.commit.index")
local actions = require("yggdrasil.commit.actions")

local M = {}

-- characters of diff the provider reads, shared fairly between the files, see yggdrasil.git.actions.trim_diff
local MAX_DIFF = 16000

-- what the franchise says while drafting, see the commit.* keys in lua/yggdrasil/franchise/lines.lua
local function say(key, vars)
  return require("yggdrasil.franchise").line("commit." .. key, vars)
end

local pending = {}
local function notify_err(msg)
  vim.notify(msg, vim.log.levels.ERROR, { title = say("title") })
end

local function notify_info(msg)
  vim.notify(msg, vim.log.levels.INFO, { title = say("title"), id = "commit_claude" })
end

local function git(root, args)
  return vim.list_extend({ "git", "-C", root }, args)
end

local provider = require("yggdrasil.git.provider")
local function draft_request(ctx, prompt, cb)
  provider.choose(ctx, "commit", function(selected)
    if not selected then
      return
    end
    -- the character speaks in the dialogue box, the bar keeps its own id so the editor's hint
    -- never replaces it
    require("yggdrasil.voice").say(
      "committing",
      require("yggdrasil.git").voice_vars(ctx.root, ctx.branch)
    )
    local task = require("yggdrasil.progress").start({
      id = "commit_claude:" .. ctx.root .. ":" .. ctx.branch,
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

local function open_editor(msg, ctx, prompt)
  local lines = vim.split(msg, "\n", { plain = true })
  vim.list_extend(lines, require("yggdrasil.git.actions").left_out_comments(ctx.skipped))
  local buf = draft.open({
    kind = "commit",
    provider = ctx.provider,
    filetype = "gitcommit",
    title = say("window"),
    label = vim.fs.basename(ctx.root)
      .. " · "
      .. ctx.branch
      .. (ctx.paths and " · selected" or " · staged"),
    key = table.concat({ ctx.root, ctx.branch, ctx.head or "", ctx.tree }, "\n"),
    lines = lines,
    diff = ctx.diff,
    submit = M.submit,
    rewrite = function(current, instructions, done)
      local request = prompt
        .. "\n\nCurrent draft:\n"
        .. actions.message(vim.split(current, "\n", { plain = true }))
        .. "\nRewrite instructions: "
        .. instructions
      draft_request(ctx, request, function(res)
        if res.code ~= 0 or vim.trim(res.stdout or "") == "" then
          return done(nil)
        end
        local output = vim.split(vim.trim(res.stdout), "\n", { plain = true })
        vim.list_extend(output, require("yggdrasil.git.actions").left_out_comments(ctx.skipped))
        done(output)
      end)
    end,
    cleanup = function(b)
      pending[b] = nil
    end,
  })
  if buf then
    pending[buf] = ctx
  end
end

local function committed(buf, ctx, msg)
  pending[buf] = nil
  require("yggdrasil.campaign").git_event(ctx, "committed", msg:match("^[^\n]+"))
  require("yggdrasil.engine").emit("Committed", { root = ctx.root, branch = ctx.branch })
  local subject = msg:match("^([^\n]+)") or ""
  local root = ctx.root
  local diff = require("yggdrasil.cinema.actions.strike").read_diff(ctx.diff)
  local blow = require("yggdrasil.branch_fight").strike(root, ctx.branch, diff.power)
  require("yggdrasil.cinema.sendoff").strike(buf, {
    foe = blow and blow.foe,
    left = blow and blow.left,
    diff = diff,
    banner = "felled",
    subtitle = subject,
    crossing_caption = "<leader>pp  ·  " .. subject,
    on_covered = function()
      draft.finish(buf)
    end,
    on_done = function(_, fought)
      if blow and not fought then
        blow.show()
      end
      require("yggdrasil.voice").say(
        "committed",
        require("yggdrasil.git").voice_vars(root, ctx.branch)
      )
      require("yggdrasil.branch_fight").check(root)
    end,
  })
  return say("done", { subject = subject })
end

-- git commit runs in the background, so a slow pre-commit hook moves the bar instead of freezing
local function commit(buf, ctx, msg)
  local tmp = vim.fn.tempname()
  vim.fn.writefile(vim.split(msg, "\n", { plain = true }), tmp)
  vim.bo[buf].modifiable = false
  local task = require("yggdrasil.progress").start({
    id = "commit_claude:" .. ctx.root .. ":" .. ctx.branch,
    title = say("title"),
    message = say("committing"),
  })
  vim.system(
    git(ctx.root, { "commit", "-F", tmp }),
    { text = true },
    vim.schedule_wrap(function(result)
      vim.fn.delete(tmp)
      if result.code ~= 0 then
        if vim.api.nvim_buf_is_valid(buf) then
          vim.bo[buf].modifiable = true
          ctx.base = ctx.tree
          ctx.paths = nil
        end
        task:fail(
          "git commit failed:\n" .. vim.trim((result.stdout or "") .. "\n" .. (result.stderr or ""))
        )
        require("yggdrasil.banner").show("died", { subtitle = say("fell") })
        return
      end
      task:done(committed(buf, ctx, msg))
    end)
  )
end

function M.submit(buf)
  local ctx = pending[buf]
  if not ctx or not vim.bo[buf].modifiable then
    return
  end

  local msg = actions.message(vim.api.nvim_buf_get_lines(buf, 0, -1, false))

  if msg == "" then
    notify_err("Commit message can't be empty.")
    return
  end

  vim.bo[buf].modifiable = false
  ctx.buf = buf
  index.request(index.stage, ctx, function(ready)
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    if not ready then
      vim.bo[buf].modifiable = true
      return notify_err(
        "Branch or changes differ from this draft. Reopen the commit and inspect the diff."
      )
    end
    commit(buf, ctx, msg)
  end)
end

local function prepare(plan)
  index.request(index.prepare, plan, function(ctx)
    if not ctx then
      return notify_err("Could not prepare a commit. Check the branch, conflicts and Git index.")
    end
    local diff = require("yggdrasil.git.actions").trim_diff(ctx.diff, MAX_DIFF)
    local log = ctx.log or ""
    ctx.quest = plan.quest
    local branch = ctx.branch

    require("yggdrasil.campaign").draft(ctx, "commit", function(vibe, context)
      if vibe == nil then
        return
      end -- user hit <Esc>
      local prompt = actions.prompt({
        style = require("yggdrasil.style").prompt_lines(),
        vibe = vim.trim(vibe),
        branch = branch,
        log = log,
        diff = diff,
      })

      prompt = prompt .. context
      draft_request(ctx, prompt, function(res)
        if res.code ~= 0 or not res.stdout or vim.trim(res.stdout) == "" then
          notify_err("Draft request failed: " .. vim.trim(res.stderr or "unknown error"))
          return
        end
        open_editor(vim.trim(res.stdout), ctx, prompt)
      end)
    end)
  end)
end

local function select_files(plan)
  require("snacks").picker.pick({
    title = "Add whole files to staged changes · Tab select · Enter preview",
    items = vim.tbl_map(function(path)
      return { text = path }
    end, plan.paths),
    format = "text",
    confirm = function(picker)
      local items = picker:selected({ fallback = true })
      picker:close()
      if #items == 0 then
        return
      end
      plan.paths = vim.tbl_map(function(item)
        return item.text
      end, items)
      vim.schedule(function()
        prepare(plan)
      end)
    end,
  })
end

function M.open()
  local root = require("yggdrasil.git").repo()
  local quest = require("yggdrasil.campaign").capture(root)
  index.request(index.selection, root, function(plan)
    if not plan then
      return notify_err("Could not inspect Git status. Check the repository and current branch.")
    end
    plan.quest = quest
    local options = {}
    local staged = "Staged hunks only"
    local related = "All related changes (whole files)"
    if plan.staged then
      table.insert(options, staged)
    end
    if #plan.paths > 0 then
      table.insert(options, related)
      table.insert(options, "Staged + choose whole files")
    end
    if #options == 0 then
      return notify_info(say("nothing"))
    end
    if root == require("yggdrasil.git").repo() then
      require("yggdrasil.cinema.route").show(2, plan.branch)
    end
    if #options == 1 then
      return prepare(plan)
    end
    vim.ui.select(options, { prompt = "Commit in " .. vim.fs.basename(root) }, function(choice)
      if not choice then
        return
      end
      if choice == staged then
        plan.paths = nil
        plan.skipped = {}
        return prepare(plan)
      end
      if choice == related then
        return prepare(plan)
      end
      select_files(plan)
    end)
  end)
end

return M
