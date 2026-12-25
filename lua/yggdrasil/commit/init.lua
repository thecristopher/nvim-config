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

-- the files of a draft against all it could take, so a part of the work is never told as the whole
local function scope(ctx)
  if not ctx.paths then
    return " · staged"
  end
  local taken, all = #ctx.paths, #ctx.all
  local count = all == 1 and "1 file" or all .. " files"
  return " · " .. (taken < all and taken .. " of " or "") .. count
end

local function open_editor(msg, ctx, prompt)
  local lines = vim.split(msg, "\n", { plain = true })
  vim.list_extend(lines, require("yggdrasil.git.actions").left_out_comments(ctx.skipped))
  local buf = draft.open({
    kind = "commit",
    provider = ctx.provider,
    filetype = "gitcommit",
    title = say("window"),
    label = vim.fs.basename(ctx.root) .. " · " .. ctx.branch .. scope(ctx),
    key = table.concat({ ctx.root, ctx.branch, ctx.head or "", ctx.tree }, "\n"),
    lines = lines,
    diff = ctx.diff,
    submit = M.submit,
    choose = ctx.paths and #ctx.all > 1 and ctx.choose or nil,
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
    require("yggdrasil.cinema.sendoff").warm(ctx.root, ctx.branch)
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
      -- the scene is over, whatever comes next has the screen
      require("yggdrasil.engine").emit("CommitSettled", { root = root, branch = ctx.branch })
    end,
  })
  return say("done", { subject = subject })
end

-- git commit runs in the background and the bar says what a slow pre-commit hook is checking. A
-- rejected commit stays on screen until you dismiss it
local function commit(buf, ctx, msg, task)
  local tmp = vim.fn.tempname()
  vim.fn.writefile(vim.split(msg, "\n", { plain = true }), tmp)
  vim.bo[buf].modifiable = false
  task:update(say("committing") .. " · Git & hooks")
  local ok, err = pcall(
    vim.system,
    git(ctx.root, { "commit", "-F", tmp }),
    { text = true, stdout = task.stream.stdout, stderr = task.stream.stderr },
    vim.schedule_wrap(function(result)
      vim.fn.delete(tmp)
      if result.code ~= 0 or (result.signal or 0) ~= 0 then
        if vim.api.nvim_buf_is_valid(buf) then
          vim.bo[buf].modifiable = true
          ctx.base = ctx.tree
          ctx.paths = nil
        end
        local log = require("yggdrasil.progress.actions.stream").lines(task.stream.log)
        local problem = task.stream.problem or vim.trim(table.concat(log, "\n")):sub(-300)
        task:fail(
          "git commit failed\n" .. problem .. "\n:YggProgress · logs and quickfix",
          { keep = true }
        )
        require("yggdrasil.banner").show("died", { subtitle = say("fell") })
        return
      end
      local summary = committed(buf, ctx, msg)
      task:done(summary .. (task.stream.hash and " · " .. task.stream.hash or ""))
    end)
  )
  if not ok then
    vim.fn.delete(tmp)
    if vim.api.nvim_buf_is_valid(buf) then
      vim.bo[buf].modifiable = true
    end
    task:fail(tostring(err))
  end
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
  local task = require("yggdrasil.progress").start({
    id = "commit_claude:" .. ctx.root .. ":" .. ctx.branch,
    title = say("title"),
    root = ctx.root,
    message = "Checking branch, index and draft",
  })
  ctx.on_stage = function()
    task:update("Staging " .. #ctx.paths .. " selected files")
  end
  index.request(index.stage, ctx, function(ready)
    ctx.on_stage = nil
    if not vim.api.nvim_buf_is_valid(buf) then
      return task:done("Draft closed")
    end
    if not ready then
      vim.bo[buf].modifiable = true
      return task:fail(
        "Branch or changes differ from this draft. Reopen the commit and inspect the diff."
      )
    end
    commit(buf, ctx, msg, task)
  end)
end

local select_files

local function prepare(plan)
  -- choosing some narrows the paths, and choosing again starts from all of them
  plan.all = plan.all or plan.paths
  index.request(index.prepare, plan, function(ctx)
    if not ctx then
      return notify_err("Could not prepare a commit. Check the branch, conflicts and Git index.")
    end
    local diff = require("yggdrasil.git.actions").trim_diff(ctx.diff, MAX_DIFF)
    local log = ctx.log or ""
    ctx.quest, ctx.all = plan.quest, plan.all
    ctx.choose = function(buf)
      select_files(plan, function()
        draft.finish(buf)
      end)
    end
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

---@param plan table
---@param picked? fun() runs before the files chosen are drafted
function select_files(plan, picked)
  require("snacks").picker.pick({
    title = "Files for this commit · Tab select",
    items = vim.tbl_map(function(path)
      return { text = path, file = vim.fs.joinpath(plan.root, path) }
    end, plan.all or plan.paths),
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
        if picked then
          picked()
        end
        prepare(plan)
      end)
    end,
  })
end

--- Drafts a commit.
---@param opts? { direct?: boolean } direct takes every related change, asking only when some are staged
function M.open(opts)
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
    if #options == 1 or (opts and opts.direct and not plan.staged) then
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
