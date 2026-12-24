-- The ticket finder: your tickets and the team's at once, any other in Jira as you type. Enter opens
-- the ticket's brief, where you choose what to do with it.
local actions = require("yggdrasil.queue.actions.search")

local M = {}

-- typing goes on for a while, Jira is asked once it stops
local PAUSE_MS = 250

local function copied(list, mine)
  return vim.tbl_map(function(issue)
    return vim.tbl_extend("force", issue, { mine = mine })
  end, list)
end

-- what other modules already read, so the list is never empty while Jira thinks
local function here()
  local found = copied(require("yggdrasil.jira").list() or {}, true)
  return vim.list_extend(found, copied(require("yggdrasil.queue.feeds").get("board"), false))
end

local function ask(text, done)
  local cfg = require("yggdrasil.jira").connection()
  if not cfg then
    return done(nil, "Jira is not set up")
  end
  require("yggdrasil.jira.client").session(cfg, function(call, err)
    if not call then
      return done(nil, err)
    end
    require("yggdrasil.queue.feeds").whoami(call, function(me)
      call("POST", "search/jql", actions.query(text), function(data, problem)
        if not data then
          return done(nil, problem)
        end
        local holders, found = require("yggdrasil.desk").holders(), {}
        for _, raw in ipairs(data.issues or {}) do
          table.insert(found, actions.found(raw, me, holders))
        end
        done(found)
      end)
    end)
  end)
end

local function format(item)
  local issue = item.issue
  return {
    { ("%-13s "):format(issue.key), "SnacksPickerLabel" },
    { issue.summary },
    { ("  %s · %s"):format(issue.status, actions.whose(issue)), "SnacksPickerComment" },
  }
end

local function failed(text, problem)
  -- Jira answers a key that does not exist with an error of its own
  local key = actions.key_of(text)
  vim.notify(
    key and ("Jira did not give %s, check the number"):format(key) or problem,
    vim.log.levels.WARN,
    { title = "Tickets", id = "yggdrasil_ticket_search" }
  )
end

--- Opens the finder.
---@param text? string what to look for from the start
function M.open(text)
  local answers, latest = {}, nil
  local function look(picker, wanted)
    latest = wanted
    if answers[wanted] or not actions.query(wanted) then
      return
    end
    vim.defer_fn(function()
      if latest ~= wanted or picker.closed then
        return
      end
      answers[wanted] = {}
      ask(wanted, function(found, problem)
        if picker.closed then
          return
        end
        if not found then
          answers[wanted] = nil
          return latest == wanted and failed(wanted, problem)
        end
        answers[wanted] = found
        if latest == wanted then
          picker:find({ refresh = true })
        end
      end)
    end, PAUSE_MS)
  end
  Snacks.picker.pick({
    source = "yggdrasil_tickets",
    title = "Tickets",
    live = true,
    search = text,
    layout = { preview = false },
    format = format,
    finder = function(_, ctx)
      local wanted = vim.trim(ctx.filter.search or "")
      look(ctx.picker, wanted)
      return vim.tbl_map(function(issue)
        return { text = issue.key .. " " .. issue.summary, issue = issue }
      end, actions.merge(wanted, here(), answers[wanted] or {}))
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          require("yggdrasil.queue").choose(item.issue)
        end)
      end
    end,
  })
end

return M
