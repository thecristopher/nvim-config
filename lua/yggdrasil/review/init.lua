-- :Review [number] picks a PR, asks the selected provider to analyze its diff and opens the verdict in a float.
-- Inside the float, d opens the diff file by file and q closes it.
local actions = require("yggdrasil.review.actions")

local M = {}

-- what the franchise says while reviewing, see the review.* keys in lua/yggdrasil/franchise/lines.lua
local function say(key, vars)
  return require("yggdrasil.franchise").line("review." .. key, vars)
end

local PR_FIELDS =
  "number,title,body,author,baseRefName,headRefName,additions,deletions,changedFiles,url"

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = say("title"), id = "yggdrasil_review" })
end

local function gh(root, args, cb)
  vim.system(vim.list_extend({ "gh" }, args), { cwd = root, text = true }, vim.schedule_wrap(cb))
end

local function open_diff(pr)
  local Diff = require("snacks.picker.source.diff")
  require("snacks").picker.pick({
    title = ("PR #%d diff"):format(pr.number),
    format = "git_status",
    preview = "diff",
    finder = function(_, ctx)
      return Diff.diff(
        { cmd = "gh", cwd = pr.root, args = { "pr", "diff", pr.url, "--color=never" } },
        ctx
      )
    end,
  })
end

local function open_report(pr, analysis)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, actions.report_lines(pr, analysis))
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].modifiable = false

  local width, height = math.floor(vim.o.columns * 0.7), math.floor(vim.o.lines * 0.75)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    border = require("yggdrasil.skin").border(),
    title = (" PR #%d  ·  d diff  ·  q close "):format(pr.number),
    title_pos = "center",
  })
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true

  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "Close review" })
  vim.keymap.set("n", "d", function()
    open_diff(pr)
  end, { buffer = buf, desc = "Open PR diff" })
end

local function analyze(pr, diff, task)
  task:update(say("reading", { number = pr.number }) .. " · " .. #diff .. " bytes", 2 / 3)
  local prompt = actions.build_prompt(pr, diff, vim.g.yggdrasil_review_lang)
  require("yggdrasil.voice").say(
    "claude_asked",
    require("yggdrasil.git").voice_vars(pr.root, pr.headRefName)
  )
  require("yggdrasil.git.provider").run(pr, prompt, function(res)
    if res.code ~= 0 or vim.trim(res.stdout or "") == "" then
      return task:fail(
        "Provider could not analyze the PR: " .. vim.trim(res.stderr or "unknown error")
      )
    end
    task:done(say("done", { number = pr.number }))
    require("yggdrasil.ui.ready").open(("Review of PR #%d"):format(pr.number), function()
      open_report(pr, res.stdout)
    end)
  end)
end

function M.review(target, root)
  root = root or require("yggdrasil.git").repo()
  local number = actions.parse_number(target)
  if not number then
    return notify("Invalid PR", vim.log.levels.ERROR)
  end
  local ref = tostring(target):match("^(https://[^/]+/[^/]+/[^/]+/pull/%d+)")
  if not ref and tostring(target):find("/", 1, true) then
    return notify("Invalid PR URL", vim.log.levels.ERROR)
  end
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_review",
    title = say("title"),
    message = say("fetching", { number = number }),
  })
  gh(root, { "pr", "view", ref or tostring(number), "--json", PR_FIELDS }, function(view)
    if view.code ~= 0 then
      return task:fail(vim.trim(view.stderr or "gh pr view failed"))
    end
    local ok, pr = pcall(vim.json.decode, view.stdout)
    if not ok or type(pr) ~= "table" then
      return task:fail("Could not read the PR details from gh")
    end

    pr.root = root
    task:update(say("diff", { number = number }), 1 / 3)
    gh(root, { "pr", "diff", pr.url, "--color=never" }, function(diff)
      if diff.code ~= 0 or vim.trim(diff.stdout or "") == "" then
        return task:fail(
          vim.trim(diff.stderr or "") ~= "" and vim.trim(diff.stderr) or "This PR has no diff"
        )
      end
      task:update("Selecting review provider", 2 / 3)
      require("yggdrasil.git.provider").choose(pr, "review", function(selected)
        if not selected then
          return task:done("Cancelled")
        end
        analyze(pr, diff.stdout, task)
      end)
    end)
  end)
end

local function pick_pr()
  local root = require("yggdrasil.git").repo()
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_review",
    title = say("title"),
    message = say("looking"),
  })
  gh(root, {
    "pr",
    "list",
    "--state",
    "open",
    "--limit",
    "50",
    "--json",
    "number,title,author,headRefName",
  }, function(res)
    if res.code ~= 0 then
      return task:fail(vim.trim(res.stderr or "gh pr list failed"))
    end
    local ok, prs = pcall(vim.json.decode, res.stdout)
    local items = actions.picker_items(ok and prs or {})
    if #items == 0 then
      task:done("No open PRs in this repo")
      return
    end
    task:done(("%d open PRs"):format(#items))

    require("snacks").picker.pick({
      title = "Review which PR?",
      items = items,
      format = "text",
      layout = { preset = "select" },
      confirm = function(picker, item)
        picker:close()
        if item then
          M.review(item.number, root)
        end
      end,
    })
  end)
end

function M.open(arg)
  if vim.fn.executable("gh") == 0 then
    return notify(
      "gh CLI not found. Install with: brew install gh && gh auth login",
      vim.log.levels.ERROR
    )
  end
  if arg and vim.trim(tostring(arg)) ~= "" then
    local number = actions.parse_number(arg)
    if not number then
      return notify("Not a PR number or url: " .. tostring(arg), vim.log.levels.ERROR)
    end
    return M.review(vim.trim(tostring(arg)))
  end
  pick_pr()
end

return M
