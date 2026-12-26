-- The day's queue on the HUD's first tab: Jira, GitHub, the quests and the desk in one ranked list,
-- each row saying why it is there and what its next step is. Built from cached answers only.
local actions = require("yggdrasil.queue.actions")
local feeds = require("yggdrasil.queue.feeds")

local M = {}

-- the Today sources whose news the rows already carry
M.COVERS = { ["yggdrasil.reviews"] = true, ["yggdrasil.ci"] = true }

local LANE_COLORS = {
  [actions.BLOCKING] = "YggHudDanger",
  [actions.DUE] = "YggHudCaution",
  [actions.ACTIVE] = "YggHudFine",
  [actions.DECIDE] = "YggHudKey",
  [actions.NEXT] = "YggHudDim",
}

local ICONS = {
  waiting = "󰈈",
  checks = "◌",
  ci = "󰅖",
  changes = "󰏫",
  merge = "󰄬",
  review = "󰈈",
  reply = "󰏫",
  quest = "◆",
  course = "◆",
  work = "󰓎",
  analyze = "󰍉",
  approve = "󰄬",
}

--- Whether the queue leads the HUD.
---@return boolean
function M.enabled()
  return vim.g.yggdrasil_queue ~= false
end

-- modules left out by vim.g.yggdrasil_modules are never loaded, so they bring nothing
local function from(name, read)
  local module = package.loaded["yggdrasil." .. name]
  return module and module[read] and module[read]() or nil
end

--- Sources without an answer must not look like an empty inbox.
---@return table<string, boolean>
function M.missing()
  local jira = not from("jira", "list")
  return {
    Reviews = not from("reviews", "list"),
    ["PR / CI"] = not feeds.available("pulls"),
    Mentions = not feeds.available("mentions"),
    ["To do"] = jira,
    Work = jira,
    Decisions = not require("yggdrasil.desk").state_dir(),
  }
end

local function current_quests()
  local campaign = package.loaded["yggdrasil.campaign"]
  local quest = campaign and campaign.active(require("yggdrasil.git").repo())
  return quest and { quest } or {}
end

local function rows(quests)
  return actions.build({
    issues = from("jira", "list"),
    reviews = from("reviews", "list"),
    run = from("ci", "latest"),
    quests = quests or current_quests(),
    courses = from("quest", "quests"),
    board = feeds.get("board"),
    mentions = feeds.get("mentions"),
    answered = feeds.get("answered"),
    pulls = feeds.get("pulls"),
    ready = feeds.ready(),
  }, {
    now = os.time(),
    today = os.date("%Y-%m-%d") --[[@as string]],
  })
end

local function details(row)
  local lines = { row.label, "", row.summary, "" }
  if row.trail then
    vim.list_extend(lines, { row.trail, "" })
  end
  for _, why in ipairs(row.why) do
    table.insert(lines, "·  " .. why)
  end
  return vim.list_extend(lines, {
    "",
    "Use      read what is asked and choose the next step",
    "Combine  open it in the browser",
  })
end

local hints = {
  review = "Review the request",
  reply = "Read the question and prepare a reply",
  changes = "Inspect the requested changes",
  merge = "Review the approved PR",
  waiting = "Check who still needs to review",
  checks = "Check the latest revision",
  ci = "Inspect the failed run",
  approve = "Review the analysis in Desk",
  analyze = "Choose who takes it, you or the team",
}

local course_hints = {
  analyze = "Return to the analysis",
  implement = "Open its repository and go on building",
  review = "Open its PR",
  qa = "Go on with the hand off to QA",
}

local function next_step(move, working)
  if working then
    return "Return to Claude"
  end
  if move.kind == "course" then
    return course_hints[move.stage]
  end
  if move.quest then
    local campaign = require("yggdrasil.campaign.actions")
    local step = campaign.steps(move.quest)[1]
    local stage = campaign.position(move.quest) or "Continue campaign"
    return campaign.guide(step) .. " · " .. stage
  end
  return hints[move.kind] or "Read the ticket and choose its next step"
end

-- a Claude that waits for you says so, one at work only says it is there
local function told(row, working)
  local waits = row.move.kind == "course" and row.lane == actions.BLOCKING
  return working and not waits and "Claude is on it" or row.why[1]
end

local function copies_item(row)
  local function use()
    require("yggdrasil.queue.moves").pick(row.copies, row.summary)
  end
  return {
    id = row.id,
    badge = "To do",
    next_step = "Choose one of them",
    hint_for = function()
      return "Choose one of them"
    end,
    reasons = { ["To do"] = "The same work, once per repository" },
    subject = row.label,
    filtered = use,
    icon = ICONS.analyze,
    icon_hl = LANE_COLORS[row.lane],
    name = row.label .. "  " .. row.summary,
    slot = "Queue",
    desc = "The same work, once per repository. Enter lists them.",
    use = use,
    check = function()
      local lines = { row.label, "", row.summary, "" }
      for _, one in ipairs(row.copies) do
        table.insert(lines, one.label .. "  " .. one.summary)
      end
      return lines
    end,
  }
end

local function item(row)
  if row.copies then
    return copies_item(row)
  end
  local moves = require("yggdrasil.queue.moves")
  local working = moves.working(row)
  return {
    id = row.id,
    badge = row.group,
    next_step = next_step(row.move, working),
    hint_for = function(group)
      return next_step(row.preferred[group], working)
    end,
    reasons = row.reasons,
    subject = row.label,
    filtered = function(group)
      moves.run(row, row.preferred[group])
    end,
    icon = working and "󰚩" or ICONS[row.move.kind],
    icon_hl = working and "YggHudFine" or LANE_COLORS[row.lane],
    name = row.label .. "  " .. (told(row, working)),
    slot = "Queue",
    desc = table.concat(vim.list_extend({ row.trail or row.summary }, row.why), "  ·  "),
    use = function()
      moves.run(row)
    end,
    check = function()
      return details(row)
    end,
    combine = function()
      moves.browse(row)
    end,
  }
end

local function refresh_item(name, desc)
  return {
    id = "queue:state",
    next_step = "Refresh Jira and GitHub",
    icon = "󰑮",
    name = name,
    slot = "Queue",
    desc = desc,
    use = function()
      M.refresh(true)
    end,
  }
end

--- Takes the next step of one assigned ticket, wherever it was picked from.
---@param issue table
function M.take(issue)
  local row = actions.build({
    issues = { issue },
    courses = from("quest", "quests"),
    ready = feeds.ready(),
  }, {
    now = os.time(),
    today = os.date("%Y-%m-%d") --[[@as string]],
  })
  for _, found in ipairs(row) do
    if found.key == issue.key then
      return require("yggdrasil.queue.moves").run(found)
    end
  end
end

--- Opens the brief of any ticket, yours or not, with everything that can be done about it.
---@param issue table as the ticket finder gives it
function M.choose(issue)
  local row = actions.single(issue, {
    mentions = feeds.get("mentions"),
    courses = from("quest", "quests"),
    ready = feeds.ready(),
  })
  require("yggdrasil.queue.moves").choose(row)
end

--- Looks for any ticket in Jira by its key or its words.
---@param text? string
function M.search(text)
  require("yggdrasil.queue.search").open(text)
end

--- The queue as HUD items, the most pressing first. A source that failed says so on the first row,
--- since a missing row could hide something that waits.
---@param quests? table[] the open quests across projects, the current project's when omitted
---@return table[]
function M.items(quests)
  if not M.enabled() then
    return {}
  end
  local found, hidden = rows(quests)
  local items = vim.tbl_map(item, found)
  if require("yggdrasil.desk.sync").waiting() then
    table.insert(items, 1, {
      id = "queue:desk",
      next_step = "Review pending changes in Desk",
      badge = "Decisions",
      reasons = { Decisions = "Ready to save, needs your yes" },
      subject = "Desk",
      icon = "󰄬",
      icon_hl = "YggHudDanger",
      name = "Desk  Ready to save, needs your yes",
      slot = "Queue",
      desc = "Today's sync read everything. Enter opens it so you approve the write.",
      use = function()
        require("yggdrasil.desk.sync").run()
      end,
    })
  end
  local problems = feeds.problems()
  if #problems > 0 then
    local said = table.concat(problems, " · ")
    table.insert(items, 1, refresh_item("The queue may be incomplete", said))
  elseif feeds.loading() then
    table.insert(items, refresh_item("Reading Jira and GitHub…", "The rest of the day is coming"))
  end
  local unowned = actions.unowned(feeds.get("board"), feeds.ready())
  if #unowned > 0 then
    table.insert(items, {
      id = "queue:board",
      icon = "󰍉",
      icon_hl = "YggHudDim",
      name = ("%d%s of the team to hand out"):format(#unowned, feeds.cut("board") and "+" or ""),
      slot = "Queue",
      desc = "Tickets nobody works on yet. Enter lists them, by priority.",
      use = function()
        require("yggdrasil.queue.moves").pick(unowned, "Tickets nobody works on yet")
      end,
    })
  end
  if hidden > 0 then
    table.insert(items, {
      id = "queue:more",
      icon = "󰓎",
      icon_hl = "YggHudDim",
      name = ("%d more in the backlog"):format(hidden),
      slot = "Queue",
      desc = "Blocked, untouched or further down. Enter opens every ticket assigned to you.",
      use = function()
        require("yggdrasil.jira").open()
      end,
    })
  end
  return items
end

--- Asks every source again, only the old answers unless forced.
---@param force? boolean
function M.refresh(force)
  if not M.enabled() then
    return
  end
  feeds.refresh(force)
  if force then
    local jira, reviews = package.loaded["yggdrasil.jira"], package.loaded["yggdrasil.reviews"]
    if jira then
      jira.refresh(true)
    end
    if reviews then
      reviews.check()
    end
  end
end

function M.setup()
  vim.api.nvim_create_user_command("Queue", function()
    M.refresh(true)
    require("yggdrasil.hud").open()
  end, { desc = "Ask Jira and GitHub again and open the day's queue" })
  vim.api.nvim_create_user_command("Ticket", function(cmd)
    M.search(cmd.args ~= "" and cmd.args or nil)
  end, { nargs = "*", desc = "Find any ticket and choose what to do with it" })
  vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained" }, {
    group = vim.api.nvim_create_augroup("yggdrasil_queue", { clear = true }),
    callback = function()
      if #vim.api.nvim_list_uis() > 0 then
        vim.schedule(function()
          M.refresh()
        end)
      end
    end,
  })
end

return M
