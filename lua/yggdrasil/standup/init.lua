-- :Standup drafts the daily standup from your own commits since the last workday, across every repo
-- the scanner knows, and your PRs gh found in the same window. Everything runs in the background.
local actions = require("yggdrasil.standup.actions")

local M = {}

-- the scan after startup waits until the first frame and the plugins are long settled
M.WARM_MS = 8000
-- repos are ranked by visits and activity, the rest rarely hold yesterday's commits
M.MAX_REPOS = 40

---@type { since: string, count: integer, prs: integer }|nil
local last = nil

local function run(cmd, opts, done)
  vim.system(
    cmd,
    vim.tbl_extend("force", { text = true, timeout = 20000 }, opts or {}),
    vim.schedule_wrap(function(result)
      done(result.code == 0, result.stdout or "")
    end)
  )
end

local function lines_of(stdout)
  return vim.split(vim.trim(stdout), "\n", { trimempty = true })
end

-- one git log per repo, all at once, then hands over the commits per repo name
local function gather_commits(email, since, done)
  local repos = require("yggdrasil.repos").list(M.MAX_REPOS)
  local by_repo, pending = {}, #repos
  if pending == 0 then
    return done(by_repo)
  end
  for _, repo in ipairs(repos) do
    run(
      {
        "git",
        "-C",
        repo,
        "log",
        "--all",
        "--no-merges",
        "--author=" .. email,
        "--since=" .. since .. "T00:00:00",
        "--format=" .. actions.LOG_FORMAT,
      },
      nil,
      function(ok, stdout)
        by_repo[vim.fs.basename(repo)] = ok and actions.parse_log(lines_of(stdout)) or {}
        pending = pending - 1
        if pending == 0 then
          done(by_repo)
        end
      end
    )
  end
end

-- the PRs touched since that day and the urls of the ones merged, both from gh search
local function gather_prs(since, done)
  if vim.fn.executable("gh") ~= 1 then
    return done({}, {})
  end
  local search = { "gh", "search", "prs", "--author=@me", "--limit", "50", "--json" }
  run(
    vim.list_extend(vim.deepcopy(search), { actions.PR_FIELDS, "--updated=>=" .. since }),
    nil,
    function(_, touched)
      run(
        vim.list_extend(vim.deepcopy(search), { "url", "--merged-at=>=" .. since }),
        nil,
        function(_, merged_out)
          local merged = {}
          for _, pr in ipairs(actions.parse_prs(merged_out)) do
            merged[pr.url] = true
          end
          done(actions.parse_prs(touched), merged)
        end
      )
    end
  )
end

--- Gathers everything the draft needs in the background.
---@param done fun(report: { since: string, by_repo: table, prs: table[], merged: table }|nil)
function M.collect(done)
  local since = actions.since(os.time())
  run({ "git", "config", "--global", "user.email" }, nil, function(ok, stdout)
    local email = vim.trim(stdout)
    if not ok or email == "" then
      return done(nil)
    end
    gather_commits(email, since, function(by_repo)
      gather_prs(since, function(prs, merged)
        local report = { since = since, by_repo = by_repo, prs = prs, merged = merged }
        last = { since = since, count = actions.commit_count(by_repo), prs = #prs }
        vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
        done(report)
      end)
    end)
  end)
end

local function show(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype = "markdown"
  local width = math.min(vim.o.columns - 8, 100)
  local height = math.min(#lines, vim.o.lines - 8)
  local skin = require("yggdrasil.skin")
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = "minimal",
    border = skin.border(),
    title = " " .. skin.title("Standup") .. " ",
    title_pos = "center",
    footer = " y copy  ·  q close ",
    footer_pos = "center",
  })
  local function close()
    pcall(vim.api.nvim_win_close, win, true)
  end
  vim.keymap.set("n", "q", close, { buffer = buf, nowait = true })
  vim.keymap.set("n", "<Esc>", close, { buffer = buf, nowait = true })
  -- the text may have been edited in the float, so what gets copied is what is there now
  vim.keymap.set("n", "y", function()
    vim.fn.setreg("+", table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"))
    vim.notify("Standup copied", vim.log.levels.INFO, { title = "Standup" })
  end, { buffer = buf, nowait = true })
end

--- Drafts the standup and shows it in a float, `y` copies it.
function M.open()
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_standup",
    title = "Standup",
    message = "Reading your commits and PRs…",
  })
  M.collect(function(report)
    if not report then
      return task:fail("git has no user.email to look for")
    end
    task:done("Standup ready")
    show(actions.draft(report))
  end)
end

--- The HUD's item for the standup, from the last draft gathered, nil before the first one.
---@return table|nil
function M.hub_item()
  if not last then
    return nil
  end
  local desc = ("%d commits and %d PRs since %s."):format(last.count, last.prs, last.since)
  return {
    icon = "󰃰",
    name = "Standup",
    slot = "Standup",
    count = last.count > 0 and last.count or nil,
    desc = desc,
    use = M.open,
    check = function()
      return { "Standup", "", desc, "", "Use drafts it from git and gh." }
    end,
  }
end

function M.setup()
  vim.api.nvim_create_user_command("Standup", M.open, { desc = "Draft the daily standup" })
  vim.defer_fn(function()
    M.collect(function() end)
  end, M.WARM_MS)
end

return M
