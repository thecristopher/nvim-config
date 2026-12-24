-- Guesses the command you need next from where the work stands, and says it in the room there is.
-- Pure logic only.
local M = {}

---@class NextStep
---@field keys string how you do it yourself
---@field text string what it does, in a few words
---@field press? string keys after <leader> that do it
---@field act? string a step without a shortcut of its own, by name

---@class NextRepo
---@field branch string
---@field base string|nil
---@field changes integer files not committed
---@field conflicts integer
---@field ahead integer commits its base does not have
---@field unpushed integer commits its remote branch does not have
---@field behind integer
---@field pull? { state: string, number?: integer }

---@class NextFacts
---@field claude? { key: string, working: boolean, offer?: { step: string, left?: integer } } the Claude on screen
---@field away? { key: string, step?: string }[] Claudes out of sight that need you
---@field builder? string ticket a Claude is building in this repository right now
---@field hud? boolean
---@field modified? boolean
---@field repo? NextRepo
---@field trial? "passed"|"failed"
---@field quest? { key: string, stage: string, left?: integer } left are the seconds before its PR opens by itself
---@field campaign? string the step Campaign has for this branch
---@field queue? fun(): string|nil the first row of the queue

local function leader(press, text)
  return { keys = "Space " .. press, press = press, text = text }
end

local function files(count)
  return count == 1 and "1 file" or count .. " files"
end

-- the way that is not the best guess, see `other` in yggdrasil.next
M.OTHER = "Space N"

local function by_itself(text, left)
  return left and ("%s, by itself in %d s"):format(text, left) or text
end

local BACK = { keys = "Ctrl-Q", text = "go back, Claude keeps working" }

local function with_claude(claude)
  local offer = claude.offer
  if not offer then
    local text = claude.working and "nothing, Claude is working" or "answer Claude"
    return { { keys = "Here", text = text }, BACK }
  end
  local steps = { { keys = "Ctrl-N", text = by_itself(offer.step, offer.left) } }
  if offer.left then
    table.insert(steps, { keys = "Any other key", text = "stay with Claude" })
  end
  table.insert(steps, BACK)
  return steps
end

local function uncommitted(steps, facts, repo)
  if repo.branch == repo.base then
    table.insert(steps, leader("gN", "new branch"))
    return
  end
  local commit = leader("pc", "commit " .. files(repo.changes))
  local suite = leader("TT", "test")
  if facts.trial == "failed" then
    suite.text = "test again"
    vim.list_extend(steps, { suite, commit })
    return
  end
  table.insert(steps, commit)
  if facts.trial ~= "passed" then
    table.insert(steps, suite)
  end
end

-- a ticket's commits lead to its PR, or back to Claude for the next one
local function publish(steps, quest, text)
  if quest.left then
    text = ("%s in %d s, any key waits"):format(text, quest.left)
  end
  table.insert(steps, { keys = "Space n", act = "publish", text = text })
  if quest.stage == "implement" then
    table.insert(steps, { keys = M.OTHER, act = "resume", text = "keep building" })
  end
end

local function committed(steps, repo, quest)
  local pull = repo.pull
  if repo.branch == repo.base then
    if repo.behind > 0 then
      table.insert(steps, leader("gj", ("pull %d commits"):format(repo.behind)))
    end
  elseif pull and pull.state == "MERGED" then
    table.insert(steps, leader("gM", "back to " .. repo.base))
  elseif repo.ahead > 0 and not pull and quest then
    publish(steps, quest, "open the PR")
  elseif repo.ahead > 0 and not pull then
    table.insert(steps, leader("pp", "open the PR"))
  elseif pull and pull.state == "OPEN" then
    if repo.unpushed > 0 and quest then
      return publish(steps, quest, "update the PR")
    end
    if repo.unpushed > 0 then
      table.insert(steps, leader("pp", "update the PR"))
    end
    table.insert(steps, { keys = "Space n", act = "pull", text = "see the PR" })
  end
end

local function in_repo(steps, facts)
  local repo = facts.repo
  if facts.builder then
    table.insert(steps, { keys = "Space n", act = "builder", text = "watch " .. facts.builder })
  elseif repo and repo.conflicts > 0 then
    table.insert(steps, leader("ps", "resolve " .. files(repo.conflicts)))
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

--- What to do now, the best guess first. There is always one.
---@param facts NextFacts
---@return NextStep[]
function M.guess(facts)
  if facts.claude then
    return with_claude(facts.claude)
  end
  local steps = {}
  if facts.hud then
    table.insert(steps, { keys = "Enter", text = "go on with the row you are on" })
  end
  local away = (facts.away or {})[1]
  if away and told_here(facts, away) then
    away = facts.away[2]
  end
  if away then
    local text = away.step and away.key .. ": " .. away.step or "answer " .. away.key
    table.insert(steps, { keys = "Space n", act = "away", text = text })
  end
  if facts.modified then
    table.insert(steps, leader("w", "save"))
  end
  in_repo(steps, facts)
  local quest = facts.quest
  if quest and quest.stage == "implement" and #steps == 0 then
    table.insert(steps, { keys = "Space n", act = "resume", text = "keep building" })
  elseif not quest and facts.campaign then
    table.insert(steps, leader("pn", facts.campaign))
  end
  if #steps < 2 and not facts.hud then
    local first = facts.queue and facts.queue()
    local text = first and "queue: " .. first or "queue"
    table.insert(steps, leader("jh", text))
  end
  if #steps < 2 then
    table.insert(steps, leader("jT", "find a ticket"))
  end
  return steps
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
    if kind:match("^[12u?] $") then
      repo.changes = repo.changes + 1
    end
    repo.branch = repo.branch or line:match("^# branch%.head (.+)$")
    local ahead, behind = line:match("^# branch%.ab %+(%d+) %-(%d+)$")
    if ahead then
      repo.unpushed, repo.behind = tonumber(ahead), tonumber(behind)
    end
  end
  return repo.branch and repo.branch ~= "(detached)" and repo or nil
end

-- what the bar keeps free around the step, its padding and separator included
local MARGIN = 4

--- The step for a bar with this much room: whole, only its keys, or nothing. One that takes itself is
--- always whole, since you have seconds to stop it.
---@param step NextStep|nil
---@param room integer columns
---@param counting? boolean
---@return string
function M.fit(step, room, counting)
  if not step then
    return ""
  end
  local whole = step.keys .. " " .. step.text
  for _, text in ipairs({ whole, step.keys }) do
    if counting or vim.fn.strdisplaywidth(text) + MARGIN <= room then
      return text
    end
  end
  return ""
end

--- The columns a drawn bar leaves empty: its widest gap.
---@param drawn string
---@return integer
function M.room(drawn)
  local widest = 0
  for gap in drawn:gmatch(" +") do
    widest = math.max(widest, #gap)
  end
  return widest
end

--- Every step in one line, for the bar over a Claude that has the whole tab.
---@param steps NextStep[]
---@return string
function M.sentence(steps)
  return table.concat(
    vim.tbl_map(function(step)
      return step.keys .. " " .. step.text
    end, steps),
    "  ·  "
  )
end

return M
