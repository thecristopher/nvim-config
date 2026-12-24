-- What a quest reads and writes in Jira, through its REST API with your own token, so every change
-- shows under your name.
local actions = require("yggdrasil.quest.actions")

local M = {}

local account

local function whoami(call, done)
  account = account or vim.tbl_get(require("yggdrasil.desk").config() or {}, "owner", "account_id")
  if account then
    return done(account)
  end
  call("GET", "myself", nil, function(data, err)
    account = data and data.accountId
    done(account, err or "Jira did not say who you are")
  end)
end

local function session(done, run)
  local cfg = require("yggdrasil.jira").connection()
  if not cfg then
    return done(nil, "Jira is not set up")
  end
  require("yggdrasil.jira.client").session(cfg, function(call, err)
    if not call then
      return done(nil, err)
    end
    whoami(call, function(me, problem)
      if not me then
        return done(nil, problem)
      end
      run(call, me)
    end)
  end)
end

local function read(call, key, done)
  call("GET", ("issue/%s?fields=status,assignee"):format(key), nil, function(data, err)
    local ticket = actions.ticket(data)
    done(ticket, not ticket and (err or ("Jira did not answer for " .. key)) or nil)
  end)
end

--- Reads where a ticket stands and who you are.
---@param key string
---@param done fun(ticket: QuestTicket|nil, me_or_problem: string|nil)
function M.read(key, done)
  session(done, function(call, me)
    read(call, key, function(ticket, err)
      done(ticket, ticket and me or err)
    end)
  end)
end

--- Reads whether you already answered a comment.
---@param key string
---@param comment string
---@param done fun(answered: boolean|nil, problem: string|nil)
function M.answered(key, comment, done)
  session(done, function(call, me)
    local path = ("issue/%s/comment?orderBy=-created&maxResults=20"):format(key)
    call("GET", path, nil, function(data, err)
      if not data then
        return done(nil, err or ("Jira did not answer for " .. key))
      end
      done(actions.answered(data, me, comment))
    end)
  end)
end

local function move(call, key, done)
  local path = ("issue/%s/transitions"):format(key)
  call("GET", path, nil, function(data, err)
    local id = actions.transition(data, actions.CODE_REVIEW)
    if not id then
      return done(nil, err or ("No single transition to " .. actions.CODE_REVIEW))
    end
    call("POST", path, { transition = { id = id } }, function(ok, problem)
      done(ok and "moved" or nil, problem)
    end)
  end)
end

--- Moves your ticket to Code Review once its PR is open. A ticket that is not yours, or already past
--- the review, stays where it is.
---@param key string
---@param done fun(result: "moved"|"already"|"skipped"|nil, problem: string|nil)
function M.to_review(key, done)
  session(done, function(call, me)
    read(call, key, function(ticket, err)
      if not ticket then
        return done(nil, err)
      end
      local step = actions.on_published(ticket, me)
      if step == "move" then
        return move(call, key, done)
      end
      done(step == "keep" and "already" or "skipped")
    end)
  end)
end

return M
