-- The steps your work allows next. <leader>n reads where it stands and shows them with their reasons,
-- and only the one you choose runs. The statusline gets a word when something cannot wait, and a
-- Claude with the whole tab says its step in the bar over it.
local actions = require("yggdrasil.next.actions")
local place = require("yggdrasil.next.place")

local M = {}

local DELAY_MS = 150

-- false for a clone already read that has no branch, so it is not read again on every buffer
---@type table<string, NextRepo|false>
local repos = {}
---@type table<string, "passed"|"failed">
local trials = {}
---@type NextAlert|nil
local alert
local waiting, reading, again = false, {}, {}

-- modules left out by vim.g.yggdrasil_modules are never loaded, so they bring nothing
local function loaded(name)
  return package.loaded["yggdrasil." .. name]
end

-- the same clone the git keys act on, so a step never speaks of another one
local function root()
  return require("yggdrasil.repos").root(vim.fs.root(0, ".git"))
end

local function on_screen()
  local tab, talk = loaded("claude_panel.tab"), loaded("quest.talk")
  local key = tab and tab.current()
  if not key then
    return nil
  end
  local run = talk and talk.get(key)
  return { key = key, working = not (run and run.idle), offer = run and run.offer }
end

local function runs()
  local talk = loaded("quest.talk")
  return talk and talk.all() or {}
end

local function out_of_sight()
  local found = {}
  for key, run in pairs(runs()) do
    if run.offer or run.waiting then
      table.insert(found, { key = key, step = run.offer and run.offer.step })
    end
  end
  table.sort(found, function(a, b)
    return a.key < b.key
  end)
  return found
end

local function quest_of(branch)
  local store = loaded("quest.store")
  local key = store and require("yggdrasil.quest.actions").key_of(branch)
  local record = key and store.get(key)
  return record and { key = key, stage = record.stage } or nil
end

local function builder(dir)
  local store = loaded("quest.store")
  for key, run in pairs(runs()) do
    if run.stage == "implement" and not run.idle and (store.get(key) or {}).dir == dir then
      return key
    end
  end
end

local function first_in_queue()
  local queue = loaded("queue")
  for _, item in ipairs(queue and queue.items() or {}) do
    if item.id ~= "queue:state" then
      return item.subject or (item.name:gsub("%s+", " "))
    end
  end
end

local function campaign_step(dir, branch)
  local campaign = loaded("campaign")
  local hint = campaign and campaign.hint(dir, branch)
  return hint and hint.step and ("%s: %s"):format(hint.ticket, hint.step:lower()) or nil
end

local function urgent_facts(dir)
  local implement = loaded("quest.stages.implement")
  return {
    countdown = implement and implement.left(),
    away = out_of_sight(),
    repo = dir and repos[dir] or nil,
  }
end

local function every_fact(dir)
  local known = urgent_facts(dir)
  known.quest = known.repo and quest_of(known.repo.branch)
  known.builder = dir and builder(dir)
  known.modified = vim.bo.buftype == "" and vim.bo.modified
  known.trial = dir and trials[dir]
  known.campaign = known.repo and campaign_step(dir, known.repo.branch)
  known.queue = first_in_queue()
  return known
end

local function draw()
  if #vim.api.nvim_list_uis() == 0 or vim.fn.getcmdwintype() ~= "" then
    return
  end
  local claude = on_screen()
  if claude then
    require("yggdrasil.claude_panel.tab").tell(claude.key, actions.beside_claude(claude))
  end
  local before = alert
  alert = not claude and actions.alert(urgent_facts(root())) or nil
  if not vim.deep_equal(before, alert) then
    require("yggdrasil.utils").refresh_statusline()
  end
end

-- the HUD already lists what waits
local function shown_alert()
  return vim.bo.filetype ~= "yggdrasil_hud" and alert or nil
end

--- What cannot wait, for the statusline: conflicts, a Claude that needs you or a PR about to open by
--- itself. Empty the rest of the time.
---@return string
function M.statusline()
  local shown = shown_alert()
  return shown and (shown.text:gsub("%%", "%%%%")) or ""
end

--- The palette slot the alert wears.
---@return string
function M.color()
  local shown = shown_alert()
  return shown and shown.color or "text"
end

--- Looks again at what cannot wait, soon and once for everything that just changed.
function M.refresh()
  if waiting then
    return
  end
  waiting = true
  vim.defer_fn(function()
    waiting = false
    draw()
  end, DELAY_MS)
end

-- one reading at a time per clone, and one more when something changed meanwhile
local function look(dir)
  dir = dir or root()
  if not dir then
    return M.refresh()
  end
  if reading[dir] then
    again[dir] = true
    return
  end
  reading[dir] = true
  place.read(dir, function(repo)
    reading[dir], repos[dir] = nil, repo or false
    if again[dir] then
      again[dir] = nil
      return look(dir)
    end
    M.refresh()
  end)
end

local ACTS = {}

function ACTS.away(key)
  local run = require("yggdrasil.quest.talk").get(key)
  if run and run.go then
    return run.go()
  end
  ACTS.claude(key)
end

function ACTS.claude(key)
  require("yggdrasil.claude_panel.tab").focus(key)
end

function ACTS.pull(url)
  vim.ui.open(url)
end

function ACTS.resume(key)
  require("yggdrasil.quest").resume(key)
end

function ACTS.publish(key)
  require("yggdrasil.quest.stages.implement").publish(key)
end

local function take(step)
  if step.act then
    return ACTS[step.act](step.target)
  end
  vim.api.nvim_feedkeys(vim.keycode("<leader>" .. step.press), "m", false)
end

local function choose(steps)
  local rows = {}
  for index, row in ipairs(actions.rows(steps)) do
    rows[steps[index]] = row
  end
  vim.ui.select(steps, {
    prompt = "Next step",
    format_item = function(step)
      return rows[step]
    end,
  }, function(step)
    if step then
      take(step)
    end
  end)
end

--- Reads where the work stands and shows its steps, the one you choose runs exactly as you read it.
function M.open()
  local dir, buf = root(), vim.api.nvim_get_current_buf()
  local function show(repo)
    if dir then
      repos[dir] = repo or false
    end
    -- you went somewhere else while git answered, so these steps are no longer yours
    if vim.api.nvim_get_current_buf() == buf then
      choose(actions.steps(every_fact(dir)))
    end
  end
  if not dir then
    return show()
  end
  place.read(dir, show)
end

local function on_trial(result)
  return function(args)
    trials[(args.data or {}).root or ""] = result
    M.refresh()
  end
end

function M.setup()
  if vim.g.vscode then
    return
  end
  local group = vim.api.nvim_create_augroup("yggdrasil_next", { clear = true })
  local function on(event, pattern, callback)
    vim.api.nvim_create_autocmd(event, { group = group, pattern = pattern, callback = callback })
  end
  on({ "BufEnter", "TabEnter", "TermOpen" }, "*", function()
    local dir = root()
    if dir and repos[dir] == nil and vim.bo.buftype == "" then
      return look(dir)
    end
    M.refresh()
  end)
  on({ "UIEnter", "FocusGained", "DirChanged" }, "*", function()
    look()
  end)
  on("BufWritePost", "*", function()
    local dir = root()
    if dir and trials[dir] == "passed" then
      trials[dir] = nil
    end
    look(dir)
  end)
  on("User", { "YggdrasilCommitted", "YggdrasilPublished" }, function(args)
    local dir = (args.data or {}).root
    trials[dir or ""] = nil
    place.forget()
    look(dir)
  end)
  on("User", "YggdrasilTrialFailed", on_trial("failed"))
  on("User", "YggdrasilTrialPassed", on_trial("passed"))
  on("User", { "YggdrasilTodayChanged", "YggdrasilQuestHint", "VeryLazy" }, M.refresh)
  -- git run in a terminal or by Claude tells nobody
  on({ "TermLeave", "TermClose" }, "*", function()
    look()
  end)
end

return M
