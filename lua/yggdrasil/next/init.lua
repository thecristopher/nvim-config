-- The command you need next: it reads where the work stands after everything you finish and says the
-- step in the statusline, or over a Claude that has the whole tab. <leader>n takes it.
local actions = require("yggdrasil.next.actions")
local place = require("yggdrasil.next.place")

local M = {}

local DELAY_MS = 150

---@type table<string, NextRepo>
local repos = {}
---@type table<string, "passed"|"failed">
local trials = {}
local steps = {}
-- the step as the bar has it now, its own columns count as free
local said = ""
local waiting, reading, again = false, {}, {}

-- modules left out by vim.g.yggdrasil_modules are never loaded, so they bring nothing
local function loaded(name)
  return package.loaded["yggdrasil." .. name]
end

local function root()
  return require("yggdrasil.repos").root()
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
  local implement = loaded("quest.stages.implement")
  local left = record and implement and implement.left(key)
  return record and { key = key, stage = record.stage, left = left } or nil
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

local function facts()
  local claude = on_screen()
  if claude then
    return { claude = claude }
  end
  local dir = root()
  local repo = dir and repos[dir]
  return {
    away = out_of_sight(),
    builder = dir and builder(dir),
    hud = vim.bo.filetype == "yggdrasil_hud",
    modified = vim.bo.buftype == "" and vim.bo.modified,
    repo = repo,
    trial = dir and trials[dir],
    quest = repo and quest_of(repo.branch),
    campaign = repo and campaign_step(dir, repo.branch),
    -- ranking the queue costs more than the rest, so it waits until nothing else is left to say
    queue = first_in_queue,
  }
end

local function draw()
  if #vim.api.nvim_list_uis() == 0 or vim.fn.getcmdwintype() ~= "" then
    return
  end
  local known = facts()
  steps = actions.guess(known)
  if known.claude then
    require("yggdrasil.claude_panel.tab").tell(known.claude.key, actions.sentence(steps))
  end
  require("yggdrasil.utils").refresh_statusline()
end

local function counting()
  local dir = root()
  local quest = dir and repos[dir] and quest_of(repos[dir].branch)
  return quest ~= nil and quest.left ~= nil
end

--- The next step for the statusline, as much of it as the other pieces leave room for. The HUD and
--- a Claude with its own tab already say theirs.
---@return string
function M.statusline()
  if vim.bo.filetype == "yggdrasil_hud" or on_screen() then
    said = ""
    return said
  end
  local ok, drawn = pcall(vim.api.nvim_eval_statusline, vim.o.statusline, {
    maxwidth = vim.o.columns,
  })
  local room = ok and actions.room(drawn.str) + vim.fn.strdisplaywidth(said) or 0
  said = actions.fit(steps[1], room, counting())
  return (said:gsub("%%", "%%%%"))
end

--- Says the next step again, soon and once for everything that just changed.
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
    reading[dir], repos[dir] = nil, repo
    if again[dir] then
      again[dir] = nil
      return look(dir)
    end
    M.refresh()
  end)
end

local ACTS = {}

function ACTS.away()
  local key = out_of_sight()[1].key
  local run = require("yggdrasil.quest.talk").get(key)
  if run and run.go then
    return run.go()
  end
  require("yggdrasil.claude_panel.tab").focus(key)
end

function ACTS.builder()
  local key = builder(root())
  if key then
    require("yggdrasil.claude_panel.tab").focus(key)
  end
end

function ACTS.pull()
  local pull = (repos[root()] or {}).pull
  if pull and pull.url then
    vim.ui.open(pull.url)
  end
end

local function quest_here()
  return quest_of((repos[root()] or {}).branch)
end

function ACTS.resume()
  local quest = quest_here()
  if quest then
    require("yggdrasil.quest").resume(quest.key)
  end
end

function ACTS.publish()
  local quest = quest_here()
  if quest then
    require("yggdrasil.quest.stages.implement").publish(quest.key)
  end
end

--- Takes the step on screen, the first one that is not a key of the window you are in.
function M.go()
  steps = actions.guess(facts())
  for _, step in ipairs(steps) do
    if step.act then
      return ACTS[step.act]()
    end
    if step.press then
      local keys = vim.keycode("<leader>" .. step.press)
      return vim.api.nvim_feedkeys(keys, "m", false)
    end
  end
end

--- Takes the other way when the row offers one, like building on instead of opening the PR.
function M.other()
  for _, step in ipairs(actions.guess(facts())) do
    if step.keys == actions.OTHER then
      return ACTS[step.act]()
    end
  end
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
  on({ "BufEnter", "TabEnter", "TextChanged", "InsertLeave", "TermOpen" }, "*", function()
    local dir = root()
    if dir and not repos[dir] and vim.bo.buftype == "" then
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
