-- One course for every ticket, from the HUD to QA: analyze it for you or for the team, build it in
-- its updated clone, move it to Code Review with its PR and hand it to QA once it is merged. A step
-- ends only when Jira or GitHub says so, never because Claude said it was done.
local actions = require("yggdrasil.quest.actions")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local M = {}

local POLL_MS = 5 * 60 * 1000
-- coming back from the browser asks GitHub again, but not on every focus
local CHECK_SECONDS = 30
-- a list from Jira counts against a quest only when it was asked for after the quest moved
local LIST_MARGIN = 60

-- a ticket that left your list is asked about this often at most
local PROGRESS_SECONDS = 5 * 60

local checked, asked = {}, {}
local timer

local function tab()
  return require("yggdrasil.claude_panel.tab")
end

local function tell(text, level)
  vim.notify(text, level or vim.log.levels.INFO, { title = "Quest" })
end

local function warn(text)
  tell(text, vim.log.levels.WARN)
end

--- Whether quests move on their own when a PR opens or merges.
---@return boolean
function M.enabled()
  return vim.g.yggdrasil_quest ~= false
end

local function refresh()
  require("yggdrasil.queue").refresh(true)
end

local function repos_dir()
  local cfg = require("yggdrasil.desk").config()
  local dir = cfg and vim.fn.expand(cfg.repos_dir) or ""
  return vim.fn.isdirectory(dir) == 1 and dir or vim.fn.getcwd()
end

local function here()
  return require("yggdrasil.repos").root() or vim.fn.getcwd()
end

-- back where the quest began, on the HUD
local function go_home(origin)
  local repos, hud = require("yggdrasil.repos"), require("yggdrasil.hud")
  if origin and origin ~= here() and repos.is_repo(origin) then
    return repos.open(origin, nil, nil, function()
      hud.open()
    end)
  end
  if origin and vim.fn.isdirectory(origin) == 1 then
    vim.fn.chdir(origin)
  end
  hud.open()
end

local function settle_analysis(run, ticket, me)
  local key, outcome = run.key, actions.analyzed(ticket, me)
  if outcome == "away" then
    return talk.close(run, talk.GOODBYE_MS, function(watching)
      tell(ticket.owner and (key .. " is with " .. ticket.owner) or (key .. " is closed"))
      refresh()
      if watching then
        go_home(run.origin)
      end
    end)
  end
  if outcome ~= "mine" then
    return
  end
  run.leaving = true
  store.advance(key, "implement", { origin = run.origin }, function()
    talk.close(run, talk.GOODBYE_MS, function(watching)
      refresh()
      if watching then
        return M.build(key)
      end
      tell(key .. " is ready to build, Enter on the HUD starts it")
    end)
  end)
end

local function settle_hand_off(run, ticket, me)
  if not actions.handed(ticket, me) then
    return talk.call_for(run)
  end
  store.remove(run.key)
  talk.close(run, talk.GOODBYE_MS, function(watching)
    refresh()
    require("yggdrasil.banner").show("great", {
      subtitle = ("%s · %s"):format(run.key, ticket.owner or "QA"),
      merchant = false,
    })
    if watching then
      go_home(run.origin)
    end
  end)
end

local SETTLE = { analyze = settle_analysis, qa = settle_hand_off }

-- a turn ended: asks Jira whether the step Claude was on is over
local function on_turn(run)
  local settle = SETTLE[run.stage]
  if not settle or run.leaving then
    return
  end
  require("yggdrasil.quest.jira").read(run.key, function(ticket, me)
    if not ticket then
      return warn(("Could not check %s in Jira: %s"):format(run.key, me))
    end
    if not run.leaving then
      settle(run, ticket, me)
    end
  end)
end

--- Has Claude analyze a ticket, to build it yourself or to hand it to somebody on the team.
---@param key string
---@param mine boolean
function M.analyze(key, mine)
  if tab().focus(key) then
    return
  end
  talk.start({
    key = key,
    stage = "analyze",
    title = mine and "Analyze for me" or "Analyze to delegate",
    prompt = actions.analyze_prompt(key, mine),
    dir = repos_dir(),
    origin = here(),
    on_turn = on_turn,
  })
end

local function summary_of(key)
  for _, issue in ipairs(require("yggdrasil.jira").list() or {}) do
    if issue.key == key then
      return issue.summary
    end
  end
  return key
end

local function implement(key, record, place)
  local resuming = not place.base and talk.remembers(record.session)
  local session = talk.start({
    key = key,
    stage = "implement",
    title = "Implement",
    prompt = not resuming and actions.implement_prompt(key, place) or nil,
    dir = record.dir,
    origin = record.origin,
    session = resuming and record.session or nil,
    on_turn = on_turn,
  })
  if session then
    store.advance(key, "implement", { session = session })
  end
end

local function arrive(key, dir)
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_quest:" .. key,
    title = "Quest",
    message = "Updating " .. vim.fs.basename(dir),
  })
  require("yggdrasil.quest.clone").prepare(dir, key, function(place, problem)
    if not place then
      return task:fail(problem or "Git did not answer")
    end
    task:done(("%s on %s"):format(vim.fs.basename(dir), place.branch))
    require("yggdrasil.campaign").track(dir, key, summary_of(key))
    implement(key, store.get(key) or { dir = dir }, place)
  end)
end

--- Opens a ticket's repository, brings its default branch up to date and has Claude build the plan.
--- A ticket already on its branch goes on from there.
---@param key string
function M.build(key)
  if tab().focus(key) then
    return
  end
  local record = store.get(key) or {}
  local origin = record.origin or here()
  local function ready(dir)
    store.advance(key, "implement", { dir = dir, origin = origin }, function(saved)
      if saved then
        arrive(key, dir)
      end
    end)
  end
  local repos = require("yggdrasil.repos")
  if not record.dir or not repos.is_repo(record.dir) then
    return require("yggdrasil.jira").ticket(key, ready, true)
  end
  if record.dir == here() then
    return ready(record.dir)
  end
  repos.open(record.dir, nil, key, ready)
end

local CONTINUE =
  "Continue the hand off to QA where it stopped. If my yes was already given and scripts/notify_qa.sh is not running, run it again."

local function hand_off(key, record, quiet)
  local dir = record.dir and vim.fn.isdirectory(record.dir) == 1 and record.dir or repos_dir()
  local continues = record.asked and talk.remembers(record.session)
  local session = talk.start({
    key = key,
    stage = "qa",
    title = "Hand off to QA",
    prompt = continues and CONTINUE or actions.qa_prompt(key, record),
    dir = dir,
    origin = record.origin,
    session = record.session,
    quiet = quiet,
    on_turn = on_turn,
  })
  if session then
    store.advance(key, "qa", { session = session, asked = true })
  end
end

-- every nvim watches the PRs, the first one to claim a merged quest is the one that hands it over
local function claim(key, base)
  store.update(key, function(record)
    if not record or record.stage ~= "review" then
      return false
    end
    record.stage, record.at = "qa", os.time()
    record.base, record.pid = base, vim.uv.os_getpid()
    return record
  end, function(record)
    if not record then
      return
    end
    tell(key .. " is merged, preparing its test cases for QA")
    local run = talk.get(key)
    if not run then
      return hand_off(key, record, true)
    end
    talk.close(run, 0, function()
      hand_off(key, record, true)
    end)
  end)
end

local function reopen(key)
  store.update(key, function(record)
    if not record or record.stage ~= "review" then
      return false
    end
    record.stage, record.at, record.prs = "implement", os.time(), nil
    return record
  end, function(record)
    if record then
      warn(("The PR of %s was closed without merging, it is back on Implement"):format(key))
    end
  end)
end

local function check_pulls(key, prs)
  require("yggdrasil.quest.pulls").read(prs, function(state, base)
    if state == "merged" then
      claim(key, base)
    elseif state == "closed" then
      reopen(key)
    end
  end)
end

-- a refused move that Jira now says was never yours leaves nothing to follow
local function forget_refused(key)
  local record = store.get(key)
  if record and record.unmoved then
    store.remove(key)
  end
end

local function to_review(key, url, dir)
  require("yggdrasil.quest.jira").to_review(key, function(result, problem)
    if result == "skipped" then
      return forget_refused(key)
    end
    if problem then
      warn(("%s did not move to %s: %s"):format(key, actions.CODE_REVIEW, problem))
    end
    store.update(key, function(record)
      record = record or { origin = dir }
      local fresh = record.stage ~= "review"
      record.stage, record.at = "review", fresh and os.time() or record.at
      record.dir, record.prs = dir or record.dir, actions.with_pull(record.prs, url)
      record.unmoved = result == nil or nil
      return record
    end)
    if result == "moved" then
      tell(key .. " is in " .. actions.CODE_REVIEW)
      require("yggdrasil.jira").refresh(true)
    end
    local run = talk.get(key)
    if run and run.stage == "implement" and run.idle then
      tab().finish(key)
    end
  end)
end

local function other_editor(record)
  return record.pid ~= nil and record.pid ~= vim.uv.os_getpid() and vim.uv.kill(record.pid, 0) == 0
end

--- Asks GitHub about the PRs under review, and Jira again for a move it refused.
function M.watch()
  if not M.enabled() or vim.fn.executable("gh") == 0 then
    return
  end
  for key, record in pairs(store.all()) do
    local due = os.time() - (checked[key] or 0) >= CHECK_SECONDS
    if record.stage == "review" and due and #(record.prs or {}) > 0 then
      checked[key] = os.time()
      if record.unmoved then
        to_review(key, record.prs[#record.prs], record.dir)
      end
      check_pulls(key, record.prs)
    end
  end
end

---@param dir string
---@param key string
local function settle_if_over(dir, key)
  require("yggdrasil.quest.jira").read(key, function(ticket, me)
    if ticket and me and actions.over(ticket, me) then
      require("yggdrasil.campaign").settle(dir, key)
    end
  end)
end

-- local progress can outlive a ticket that moved on outside the editor, so Jira is asked about one
-- that left your list
local function settle_progress(issues)
  local dir = here()
  local key = require("yggdrasil.campaign").building(dir)
  if not key or os.time() - (asked[key] or 0) < PROGRESS_SECONDS then
    return
  end
  for _, issue in ipairs(issues) do
    if issue.key == key then
      return
    end
  end
  asked[key] = os.time()
  settle_if_over(dir, key)
end

-- a ticket reassigned or closed by hand in Jira ends its quest here too
local function sweep()
  local jira = require("yggdrasil.jira")
  local issues, fetched = jira.list(), jira.fetched()
  if not issues or not fetched then
    return
  end
  for key, record in pairs(store.all()) do
    local settled = fetched - record.at > LIST_MARGIN
    if
      settled
      and not talk.get(key)
      and not other_editor(record)
      and actions.gone(key, record, issues)
    then
      store.remove(key)
    end
  end
  settle_progress(issues)
end

--- Goes on with an open quest from its current step.
---@param key string
function M.resume(key)
  if tab().focus(key) then
    return
  end
  local record = store.get(key)
  if not record then
    return warn(key .. " has no open quest")
  end
  if record.stage == "implement" then
    return M.build(key)
  end
  if record.stage == "review" then
    checked[key] = nil
    M.watch()
    return vim.ui.open(record.prs[#record.prs])
  end
  if other_editor(record) then
    return tell(key .. " is being handed to QA in another editor window")
  end
  store.advance(key, "qa", { pid = vim.uv.os_getpid() }, function(saved)
    if saved then
      hand_off(key, saved, false)
    end
  end)
end

--- The open quests as the queue tells them, analyses under way included.
---@return table<string, { stage: QuestStage, waiting: boolean, elsewhere: boolean }>
function M.quests()
  local open = {}
  for key, record in pairs(store.all()) do
    open[key] = { stage = record.stage, waiting = false, elsewhere = other_editor(record) }
  end
  for key, run in pairs(talk.all()) do
    open[key] = { stage = run.stage, waiting = run.waiting == true, elsewhere = false }
  end
  return open
end

local function on_published(data)
  local key = actions.key_of(data.branch)
  if M.enabled() and key and data.url then
    to_review(key, data.url, data.root)
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_quest", { clear = true })
  local function on(event, pattern, callback)
    vim.api.nvim_create_autocmd(event, { group = group, pattern = pattern, callback = callback })
  end
  on("User", "YggdrasilClaude", function(args)
    if args.data and args.data.event then
      talk.on_event(args.data.event)
    end
  end)
  on("User", "YggdrasilPublished", function(args)
    on_published(args.data or {})
  end)
  on("User", "YggdrasilJiraChanged", sweep)
  on({ "VimEnter", "FocusGained" }, "*", function()
    if #vim.api.nvim_list_uis() > 0 then
      vim.schedule(M.watch)
    end
  end)
  if not timer then
    timer = assert(vim.uv.new_timer())
    timer:start(POLL_MS, POLL_MS, vim.schedule_wrap(M.watch))
    timer:unref()
  end
end

return M
