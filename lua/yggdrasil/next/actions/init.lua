-- Reads where the work stands: every step it allows with its reason for the panel, and the one thing
-- urgent enough for the statusline. Pure logic only.
local is_unrelated = require("yggdrasil.git.actions").is_unrelated

local M = {}

---@class NextStep
---@field keys string how you do it yourself
---@field text string what it does, in a few words
---@field why string what makes it the step
---@field press? string keys after <leader> that do it
---@field act? string a step without a shortcut of its own, by name
---@field target? string what the act works on, so it never moves to something else

---@class NextPull
---@field state string
---@field url? string
---@field number? integer

---@class NextRepo
---@field branch string
---@field base string|nil
---@field changes integer files not committed, without the ones a commit always leaves out
---@field conflicts integer
---@field ahead integer commits its base does not have
---@field unpushed integer commits its remote branch does not have
---@field behind integer
---@field pull? NextPull
---@field pull_unknown? boolean GitHub did not answer, so there may be a PR

---@class NextAway
---@field key string
---@field step? string

---@class NextQuest
---@field key string
---@field stage string

---@class NextFacts
---@field countdown? integer seconds before a PR opens by itself
---@field away? NextAway[] Claudes out of sight that need you
---@field builder? string ticket a Claude is building in this repository right now
---@field modified? boolean
---@field repo? NextRepo
---@field trial? "passed"|"failed"
---@field quest? NextQuest
---@field campaign? string the step Campaign has for this branch
---@field queue? string the first row of the queue

---@class NextAlert
---@field text string
---@field color string palette slot

local function leader(press, text, why)
  return { keys = "Space " .. press, press = press, text = text, why = why }
end

local function act(name, target, text, why)
  return { keys = "", act = name, target = target, text = text, why = why }
end

local function count(number, thing)
  return ("%d %s%s"):format(number, thing, number == 1 and "" or "s")
end

local function uncommitted(steps, facts, repo)
  local changed = count(repo.changes, "file") .. " changed"
  if repo.branch == repo.base then
    table.insert(steps, leader("gN", "new branch", changed .. " on " .. repo.base))
    return
  end
  local commit = leader("pc", "commit", changed)
  if facts.trial == "failed" then
    vim.list_extend(steps, { leader("TT", "test again", "the last run failed"), commit })
    return
  end
  table.insert(steps, commit)
  if facts.trial ~= "passed" then
    table.insert(steps, leader("TT", "test", "not tested since the last change"))
  end
end

-- a ticket's commits lead to its PR, or back to Claude for the next one
local function publish(steps, quest, text, why)
  if not quest then
    table.insert(steps, leader("pp", text, why))
    return
  end
  table.insert(steps, act("publish", quest.key, text, why))
  if quest.stage == "implement" then
    table.insert(steps, act("resume", quest.key, "keep building", quest.key .. " goes on"))
  end
end

local function on_base(steps, repo)
  if repo.behind > 0 then
    table.insert(steps, leader("gj", "pull", count(repo.behind, "new commit")))
  end
end

local function without_pull(steps, repo, quest)
  if repo.ahead == 0 then
    return
  end
  local commits = count(repo.ahead, "commit")
  if repo.pull_unknown then
    publish(steps, quest, "open or update the PR", "GitHub did not say if there is one")
  elseif repo.pull then
    publish(steps, quest, "open the PR", commits .. ", the last PR was closed")
  else
    publish(steps, quest, "open the PR", commits .. " without a PR")
  end
end

local function committed(steps, repo, quest)
  local pull = repo.pull
  if repo.branch == repo.base then
    on_base(steps, repo)
  elseif not pull or pull.state == "CLOSED" then
    without_pull(steps, repo, quest)
  elseif pull.state == "MERGED" then
    table.insert(steps, leader("gM", "back to " .. repo.base, "the PR is merged"))
  else
    if repo.unpushed > 0 then
      publish(steps, quest, "update the PR", count(repo.unpushed, "commit") .. " not in it yet")
    end
    table.insert(steps, act("pull", pull.url, "see the PR", "it is open"))
  end
end

local function in_repo(steps, facts)
  local repo = facts.repo
  if facts.builder then
    local why = "Claude builds in this repository"
    table.insert(steps, act("claude", facts.builder, "watch " .. facts.builder, why))
  elseif repo and repo.conflicts > 0 then
    local why = count(repo.conflicts, "file") .. " in conflict"
    table.insert(steps, leader("ps", "resolve", why))
  elseif repo and repo.changes > 0 then
    uncommitted(steps, facts, repo)
  elseif repo then
    committed(steps, repo, facts.quest)
  end
end

-- a ticket whose commits are all in says its own next step, with the way back to its Claude
local function told_here(facts, away)
  local repo, quest = facts.repo, facts.quest
  return away.step ~= nil
    and repo ~= nil
    and quest ~= nil
    and quest.key == away.key
    and repo.changes == 0
    and repo.ahead > 0
end

--- Every step the work allows now, the most pressing first and the way to more work last.
---@param facts NextFacts
---@return NextStep[]
function M.steps(facts)
  local steps = {}
  for _, away in ipairs(facts.away or {}) do
    if not told_here(facts, away) then
      local text = away.step and away.key .. ": " .. away.step or "answer " .. away.key
      table.insert(steps, act("away", away.key, text, "its Claude waits for you"))
    end
  end
  if facts.modified then
    table.insert(steps, leader("w", "save", "this file has unsaved changes"))
  end
  in_repo(steps, facts)
  local quest = facts.quest
  if quest and quest.stage == "implement" and #steps == 0 then
    table.insert(steps, act("resume", quest.key, "keep building", quest.key .. " goes on"))
  elseif not quest and facts.campaign then
    table.insert(steps, leader("pn", facts.campaign, "Campaign's next step"))
  end
  table.insert(steps, leader("jh", "open the queue", facts.queue or "the rest of the day"))
  table.insert(steps, leader("jT", "find a ticket", "any other work"))
  return steps
end

--- The one thing that cannot wait, nil on any other moment. It never depends on the room left, so it
--- never moves the rest of the bar twice.
---@param facts NextFacts
---@return NextAlert|nil
function M.alert(facts)
  local repo, away = facts.repo, facts.away or {}
  if facts.countdown then
    return { text = ("󱎫 PR in %d s, any key waits"):format(facts.countdown), color = "yellow" }
  end
  if repo and repo.conflicts > 0 then
    return { text = "󰀦 " .. count(repo.conflicts, "conflict"), color = "red" }
  end
  if #away > 0 then
    local more = #away > 1 and (" +%d"):format(#away - 1) or ""
    return { text = ("󰚩 %s waits%s"):format(away[1].key, more), color = "peach" }
  end
end

--- One row per step in aligned columns: what it does, why and the keys that do it without the panel.
---@param steps NextStep[]
---@return string[]
function M.rows(steps)
  local widths = { text = 0, why = 0 }
  for _, step in ipairs(steps) do
    for column, width in pairs(widths) do
      widths[column] = math.max(width, vim.api.nvim_strwidth(step[column]))
    end
  end
  local function pad(text, width)
    return text .. (" "):rep(width - vim.api.nvim_strwidth(text))
  end
  return vim.tbl_map(function(step)
    local row = { pad(step.text, widths.text), pad(step.why, widths.why), step.keys }
    return vim.trim(table.concat(row, "   "))
  end, steps)
end

--- What to do in front of a Claude that has the whole tab, in one line for the bar over it.
---@param claude { working: boolean, offer?: { step: string, left?: integer } }
---@return string
function M.beside_claude(claude)
  local offer = claude.offer
  local said
  if not offer then
    said = { claude.working and "Claude is working" or "Answer Claude" }
  elseif offer.left then
    said = {
      ("Ctrl-N %s, by itself in %d s"):format(offer.step, offer.left),
      "Any other key stay with Claude",
    }
  else
    said = { "Ctrl-N " .. offer.step }
  end
  table.insert(said, "Ctrl-Q go back, Claude keeps working")
  return table.concat(said, "  ·  ")
end

-- git quotes the names with odd characters
local function left_out(line)
  local path = line:match('^%? "?(.-)"?$')
  return path ~= nil and is_unrelated(path)
end

--- The state of a clone from `git status --porcelain=v2 --branch`.
---@param raw string
---@return NextRepo|nil nil without a branch
function M.status(raw)
  local repo = { changes = 0, conflicts = 0, ahead = 0, unpushed = 0, behind = 0 }
  for line in raw:gmatch("[^\n]+") do
    local kind = line:sub(1, 2)
    if kind == "u " then
      repo.conflicts = repo.conflicts + 1
    end
    if kind:match("^[12u?] $") and not left_out(line) then
      repo.changes = repo.changes + 1
    end
    repo.branch = repo.branch or line:match("^# branch%.head (.+)$")
    local behind = line:match("^# branch%.ab %+%d+ %-(%d+)$")
    if behind then
      repo.behind = tonumber(behind)
    end
  end
  return repo.branch and repo.branch ~= "(detached)" and repo or nil
end

return M
