-- The branch's CI run in the statusline, asked to gh in the background. A run that finishes while
-- you work gets its verdict as a banner, :CI or <leader>gi opens it in the browser.
local actions = require("yggdrasil.ci.actions")

local M = {}

---@type table|nil
local run = nil
local root = nil
---@type string|nil
local branch = nil
local timer = nil
local asking = false
local focused = true
local publication

local function enabled()
  return vim.g.yggdrasil_ci ~= false and vim.fn.executable("gh") == 1
end

local function words()
  return require("yggdrasil.franchise").current().ci
end

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  -- on the branch's section of the statusline, so they wear its background
  vim.api.nvim_set_hl(0, "YggCiRunning", { fg = p.yellow, bg = p.surface1 })
  vim.api.nvim_set_hl(0, "YggCiPassed", { fg = p.green, bg = p.surface1 })
  vim.api.nvim_set_hl(0, "YggCiFailed", { fg = p.red, bg = p.surface1, bold = true })
end

local GROUPS = { running = "YggCiRunning", passed = "YggCiPassed", failed = "YggCiFailed" }

local function announce(verdict)
  local text = words()[verdict]
  if verdict == "passed" then
    require("yggdrasil.banner").show("felled", { subtitle = text })
  else
    require("yggdrasil.banner").show("died", { subtitle = text })
  end
  require("yggdrasil.voice").say("ci_" .. verdict, { branch = branch or "" })
end

local function settle(next_run)
  if publication and vim.uv.now() > publication.expires then
    publication = nil
  end
  if
    publication
    and next_run
    and actions.matches(publication, root, branch, next_run)
    and publication.state ~= next_run.state
  then
    publication.state = next_run.state
    vim.notify(
      next_run.workflow .. " · " .. next_run.state,
      next_run.state == "failed" and vim.log.levels.WARN or vim.log.levels.INFO,
      { id = "pr_helper:" .. root .. ":" .. branch, title = "PR · " .. branch }
    )
    if next_run.state ~= "running" then
      publication = nil
    end
  end
  local verdict = actions.finished(run, next_run)
  local changed = not vim.deep_equal(run, next_run)
  run = next_run
  require("yggdrasil.utils").refresh_statusline()
  if changed then
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
  end
  if verdict then
    announce(verdict)
  end
end

local schedule

-- the commit GitHub has, a local one it never saw has no run
local function pushed_tip(dir, name, done)
  vim.system(
    { "git", "rev-parse", "--verify", "--quiet", "refs/remotes/origin/" .. name },
    { cwd = dir, text = true, timeout = 3000 },
    vim.schedule_wrap(function(result)
      done(result.code == 0 and vim.trim(result.stdout) or nil)
    end)
  )
end

---@param dir string
---@param name string
---@param answered boolean false when gh failed, which says nothing about the run already known
---@param next_run table|nil
local function finish(dir, name, answered, next_run)
  asking = false
  if not enabled() then
    return
  end
  local repos = require("yggdrasil.repos")
  if dir ~= repos.root() or name ~= repos.branch(dir) then
    settle(nil)
    return M.check()
  end
  if answered then
    settle(next_run)
  end
  schedule()
end

local function poll(dir, name, sha)
  if not sha then
    return finish(dir, name, true, nil)
  end
  local args = {
    "gh",
    "run",
    "list",
    "--branch",
    name,
    "--commit",
    sha,
    "--limit",
    "100",
    "--json",
    actions.FIELDS,
  }
  vim.system(
    args,
    { cwd = dir, text = true, timeout = 20000 },
    vim.schedule_wrap(function(result)
      pushed_tip(dir, name, function(current)
        if current ~= sha then
          asking = false
          settle(nil)
          return M.check()
        end
        local answered = result.code == 0
        finish(dir, name, answered, answered and actions.parse(result.stdout, sha) or nil)
      end)
    end)
  )
end

--- Check all workflows for the last pushed commit of the branch without blocking the editor.
function M.check()
  if not enabled() or asking then
    return
  end
  local repos = require("yggdrasil.repos")
  local dir = repos.root()
  local name = dir and repos.branch(dir)
  if dir ~= root or name ~= branch then
    settle(nil)
  end
  root, branch = dir, name
  if not dir or not name then
    return schedule()
  end
  asking = true
  pushed_tip(dir, name, function(sha)
    if run and run.sha ~= sha then
      settle(nil)
    end
    poll(dir, name, sha)
  end)
end

-- the next question waits longer while nothing runs, and none goes out while nvim is unfocused
schedule = function()
  if not timer then
    return
  end
  timer:stop()
  timer:start(
    actions.poll_ms(run),
    0,
    vim.schedule_wrap(function()
      if focused then
        M.check()
      end
    end)
  )
end

--- Asks again a little after a push, once GitHub had the time to start the new run.
function M.soon()
  vim.defer_fn(M.check, actions.AFTER_PUSH_MS)
end

--- The statusline piece: a run going or failed in the franchise's words. A passed one already had its
--- banner and needs nothing from you, so it is empty.
---@return string
function M.statusline()
  if not run or not actions.needs_you(run) then
    return ""
  end
  return ("%%#%s#%s%%*"):format(GROUPS[run.state], actions.label(run, words()))
end

--- The branch's latest run with the branch it belongs to, nil until gh answered with one.
---@return table|nil
function M.latest()
  return run and vim.tbl_extend("force", run, { branch = branch or "" }) or nil
end

--- The HUD's Today item: the branch's latest run, nil until gh answered with one.
---@return table|nil
function M.hub_item()
  if not run then
    return nil
  end
  local current = run
  local label = actions.label(current, words())
  return {
    icon = actions.GLYPHS[run.state],
    icon_hl = GROUPS[run.state],
    name = words()[run.state],
    slot = "CI",
    desc = ("%s on %s, %s."):format(label, branch or "this branch", run.workflow),
    use = M.open,
    check = function()
      return vim.list_extend({
        label,
        "",
        "Branch    " .. (branch or "?"),
        "Commit    " .. current.sha:sub(1, 8),
        "",
        current.url,
      }, current.details or {})
    end,
  }
end

local function show_log(excerpt, url)
  local lines = #excerpt.lines > 0 and excerpt.lines or { "gh returned no log for this run" }
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  local width = math.min(vim.o.columns - 8, 120)
  local height = math.min(#lines, vim.o.lines - 8)
  local title = words().failed .. (excerpt.title and ("  ·  " .. excerpt.title) or "")
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    title = " " .. require("yggdrasil.skin").title(title) .. " ",
    title_pos = "center",
    footer = " o open in the browser  ·  q close ",
    footer_pos = "center",
  })
  -- the error is at the end of the step
  vim.api.nvim_win_set_cursor(win, { #lines, 0 })
  local function close()
    pcall(vim.api.nvim_win_close, win, true)
  end
  vim.keymap.set("n", "q", close, { buffer = buf, nowait = true })
  vim.keymap.set("n", "<Esc>", close, { buffer = buf, nowait = true })
  vim.keymap.set("n", "o", function()
    close()
    vim.ui.open(url)
  end, { buffer = buf, nowait = true })
end

-- a failed run explains itself: the end of the step that broke, asked to gh in the background
---@param failed { id: integer, url: string }
local function open_failed(failed)
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_ci_log",
    title = "CI",
    message = "Reading the failed step…",
  })
  vim.system(
    { "gh", "run", "view", tostring(failed.id), "--log-failed" },
    { cwd = root, text = true, timeout = 30000 },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        task:fail("gh could not read the log, opening the run instead")
        return vim.ui.open(failed.url)
      end
      task:done(words().failed)
      require("yggdrasil.ui.ready").open("CI log", function()
        show_log(actions.failed_excerpt(result.stdout), failed.url)
      end)
    end)
  )
end

--- Opens the latest run: the failing step's log when it failed, the browser otherwise.
function M.open()
  if run and run.state == "failed" and run.id then
    return open_failed({ id = run.id, url = run.url })
  end
  if run and run.url ~= "" then
    return vim.ui.open(run.url)
  end
  vim.notify("No CI run on this branch yet", vim.log.levels.INFO, { title = "CI" })
  M.check()
end

function M.apply_settings()
  if not enabled() then
    if timer then
      timer:stop()
    end
    run = nil
  elseif focused then
    M.check()
  end
end

function M.setup()
  define_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_ci", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilPublished",
    callback = function(ev)
      local data = ev.data
      if enabled() and data and data.head then
        publication = {
          root = data.root,
          branch = data.branch,
          head = data.head,
          expires = vim.uv.now() + 3600000,
        }
        M.soon()
      end
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_highlights })
  vim.api.nvim_create_autocmd("FocusLost", {
    group = group,
    callback = function()
      focused = false
    end,
  })
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      focused = true
      M.check()
    end,
  })
  -- a new repo or a new branch has its own run, the old one says nothing about it
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      run = nil
      M.check()
    end,
  })
  vim.api.nvim_create_user_command("CI", function(opts)
    if opts.bang and run and run.id and root then
      return require("yggdrasil.ci.progress").inspect(run, root)
    end
    M.open()
  end, { bang = true, desc = "Open CI or inspect jobs with !" })
  timer = assert(vim.uv.new_timer())
  vim.defer_fn(M.check, 3000)
end

return M
