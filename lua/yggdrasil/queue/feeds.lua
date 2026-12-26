-- The queue's own answers, fetched in the background and kept in memory: the team's board, the
-- mentions nobody answered and your open PRs. What the desk analyzed is read from its state folder.
local actions = require("yggdrasil.queue.actions.feeds")

local M = {}

-- a feed asks again only when its last answer is this old
M.TTL = 5 * 60
-- the comments you said need no answer, by id
-- a week of mentions fits in two pages, the third is only a stop
local MENTION_PAGES = 3
-- four pages are 200 tickets, more than anybody hands out from a list
local BOARD_PAGES = 4

---@type table<string, { value?: table[], asked?: integer, running?: boolean, problem?: string, cut?: boolean }>
local feeds = { board = {}, mentions = {}, answered = {}, pulls = {} }
local account

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

-- the last good answer stays when a new one fails, the problem is said beside it
local function settle(feed, value, problem)
  local fresh = value ~= nil and not vim.deep_equal(feed.value, value)
  local moved = fresh or feed.problem ~= problem
  feed.running, feed.problem = false, problem
  feed.value = value or feed.value
  if moved then
    changed()
  end
end

local function due(feed, force)
  return not feed.running and (force or not feed.asked or os.time() - feed.asked >= M.TTL)
end

local function start(feed)
  feed.running, feed.asked = true, os.time()
end

local function desk()
  return require("yggdrasil.desk").config() or {}
end

local function ask_board(call, team_jql)
  local feed = feeds.board
  local holders = require("yggdrasil.desk").holders()
  local found, page = {}, 0
  local function read(token)
    page = page + 1
    call("POST", "search/jql", actions.board_query(team_jql, holders, token), function(data, err)
      if not data then
        return settle(feed, nil, err)
      end
      vim.list_extend(found, actions.board(data.issues or {}, holders))
      local more = actions.next_page(data)
      if more and page < BOARD_PAGES then
        return read(more)
      end
      feed.cut = more ~= nil
      settle(feed, found)
    end)
  end
  read()
end

--- Your own account id: the desk's config knows it, Jira says it otherwise.
---@param call function Jira's client
---@param done fun(account: string|nil, problem: string|nil)
function M.whoami(call, done)
  account = account or vim.tbl_get(desk(), "owner", "account_id")
  if account then
    return done(account)
  end
  call("GET", "myself", nil, function(data, err)
    account = data and data.accountId
    done(account, err or "Jira did not say who you are")
  end)
end

local function ask_mentions(call, who)
  local feed, found, answered, page = feeds.mentions, {}, {}, 0
  local now = os.time()
  local since = now - actions.MENTION_DAYS * 86400
  local function read(token)
    page = page + 1
    local query = actions.mentions_query(who)
    query.nextPageToken = token
    call("POST", "search/jql", query, function(data, err)
      if not data then
        return settle(feed, nil, err)
      end
      for _, raw in ipairs(data.issues or {}) do
        local mention = actions.mention(raw, who, since)
        if mention then
          table.insert(found, mention)
        end
        if actions.answered(raw, who, now) then
          table.insert(answered, raw.key)
        end
      end
      local more = type(data.nextPageToken) == "string" and data.nextPageToken or nil
      if more and page < MENTION_PAGES then
        return read(more)
      end
      feeds.answered.value = answered
      settle(feed, found, more and "Only the latest mentions were read" or nil)
    end)
  end
  read()
end

local function refresh_jira(force)
  local cfg = require("yggdrasil.jira").connection()
  local team_jql = desk().team_jql
  local board = type(team_jql) == "string" and due(feeds.board, force)
  local mentions = due(feeds.mentions, force)
  if not cfg or not (board or mentions) then
    return
  end
  local wanted = {}
  if board then
    start(feeds.board)
    table.insert(wanted, feeds.board)
  end
  if mentions then
    start(feeds.mentions)
    table.insert(wanted, feeds.mentions)
  end
  require("yggdrasil.jira.client").session(cfg, function(call, err)
    if not call then
      for _, feed in ipairs(wanted) do
        settle(feed, nil, err)
      end
      return
    end
    if board then
      ask_board(call, team_jql)
    end
    if mentions then
      M.whoami(call, function(who, problem)
        if not who then
          return settle(feeds.mentions, nil, problem)
        end
        ask_mentions(call, who)
      end)
    end
  end)
end

local function refresh_pulls(force)
  local feed = feeds.pulls
  if vim.fn.executable("gh") == 0 or not due(feed, force) then
    return
  end
  start(feed)
  vim.system(
    { "gh", "api", "graphql", "-f", "query=" .. actions.PULLS_QUERY },
    { text = true, timeout = 20000 },
    vim.schedule_wrap(function(result)
      local pulls = result.code == 0 and actions.pulls(result.stdout) or nil
      settle(feed, pulls, not pulls and "GitHub did not answer for your PRs" or nil)
    end)
  )
end

--- Asks again whatever is old, all of it when forced.
---@param force? boolean
function M.refresh(force)
  refresh_jira(force)
  refresh_pulls(force)
end

--- The last answer of a feed, empty before the first one.
---@param name "board"|"mentions"|"answered"|"pulls"
---@return table[]
function M.get(name)
  local value = feeds[name].value or {}
  if name == "pulls" and feeds.pulls.problem then
    return vim.tbl_map(function(pr)
      return vim.tbl_extend("force", pr, { stale = true })
    end, value)
  end
  if name ~= "mentions" then
    return value
  end
  return actions.waiting(value, require("yggdrasil.memory").all("dismissed"))
end

--- Whether a feed has more than what was read.
---@param name "board"
---@return boolean
function M.cut(name)
  return feeds[name].cut == true
end

--- Takes a mention off the queue without answering it. Only this machine knows, Jira is not told.
---@param comment string the comment's id
function M.dismiss(comment)
  require("yggdrasil.memory").update("dismissed", tostring(comment), function()
    return os.time()
  end, function(saved)
    if saved then
      return changed()
    end
    vim.notify("The mention could not be dismissed", vim.log.levels.WARN, { title = "Queue" })
  end)
end

--- Whether the last request returned a complete answer.
---@param name "mentions"|"pulls"
---@return boolean
function M.available(name)
  return feeds[name].value ~= nil and not feeds[name].problem
end

--- The tickets the desk analyzed that wait on your approval.
---@return table<string, boolean>
function M.ready()
  local dir = require("yggdrasil.desk").state_dir()
  return actions.ready(
    dir and require("yggdrasil.utils").read_json_state(dir .. "/analyses.json") or nil
  )
end

--- What each feed could not read, empty when all is well.
---@return string[]
function M.problems()
  local said = {}
  for _, name in ipairs({ "mentions", "board", "pulls" }) do
    local problem = feeds[name].problem
    if problem and not vim.tbl_contains(said, problem) then
      table.insert(said, problem)
    end
  end
  return said
end

--- Whether a feed is still waiting for its first answer.
---@return boolean
function M.loading()
  for _, feed in pairs(feeds) do
    if feed.running and not feed.value then
      return true
    end
  end
  return false
end

return M
