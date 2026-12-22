-- Reviews opened here are watched for new GitHub decisions, never terminal verdicts.
local M = {}
local github = require("yggdrasil.reviews.github")
local pending, busy = {}, {}
-- the tab each review asked from the queue opens in, by the PR's address
local places = {}
local last

local function tell(text, level)
  vim.notify(text, level or vim.log.levels.INFO, { title = "Reviews" })
end

local function start(prompt, place, entry)
  if place then
    return require("yggdrasil.claude_panel.tab").open({
      id = place.id,
      title = place.title,
      prompt = prompt,
      dir = vim.fn.getcwd(),
      -- a review left halfway can be picked up again
      on_done = function()
        entry.started = nil
      end,
    })
  end
  if vim.fn.executable("claude") == 0 then
    return false
  end
  local terminal = require("claudecode.terminal")
  if terminal.get_active_terminal_bufnr() then
    -- Keep the user's current conversation and any unsent draft untouched.
    Snacks.terminal.open(
      { "claude", "--settings", vim.fn.stdpath("config") .. "/claude-settings.json", prompt },
      {
        win = { position = "right", width = 0.48 },
        env = require("yggdrasil.editing").environment(),
      }
    )
  else
    terminal.open(nil, "'" .. prompt .. "'")
    return terminal.get_active_terminal_bufnr() ~= nil
  end
  return true
end

local function watch(item)
  local url = item.url
  local previous = pending[url]
  if previous and previous.head == item.head and previous.viewer == item.viewer then
    return previous
  end
  local entry = {
    head = item.head,
    viewer = item.viewer,
    baseline = item.decision and item.decision.id,
    at = os.time(),
  }
  pending[url] = entry
  return entry
end

local function sync(item)
  local url = item.url
  busy[url] = true
  require("yggdrasil.reviews.jira").sync(item, function(message, err)
    busy[url] = nil
    if err then
      return tell(err .. " · Retry with :ReviewSync " .. url, vim.log.levels.WARN)
    end
    tell(message)
  end)
end

local function launch(item)
  local prompt = github.prompt(item)
  local entry = watch(item)
  local place = places[item.url]
  places[item.url] = nil
  if not prompt then
    return tell("You already reviewed this revision")
  end
  if entry.started then
    return tell("Claude already started this revision")
  end
  local ok, started = pcall(start, prompt, place, entry)
  if not ok or not started then
    return tell(
      "Could not start Claude. Check the CLI and open Reviews again.",
      vim.log.levels.WARN
    )
  end
  entry.started = true
end

local function handle(item, mode)
  local url = item.url
  local entry = pending[url]
  if not item.open or item.author == item.viewer then
    pending[url] = nil
    if mode ~= "poll" then
      tell("Skipped closed, merged or own PR")
    end
    return
  end
  if mode == "manual" then
    if not item.decision then
      return tell("No approval or requested changes by you on this revision")
    end
    pending[url] = nil
    return sync(item)
  end
  if
    entry
    and (entry.viewer ~= item.viewer or entry.head ~= item.head or os.time() - entry.at > 7200)
  then
    pending[url], entry = nil, nil
  end
  if entry and item.decision and item.decision.id ~= entry.baseline then
    entry.baseline = item.decision.id
    return sync(item)
  end
  if mode == "poll" then
    return
  end
  launch(item)
end

local function read(url, mode)
  if busy[url] then
    if mode ~= "poll" then
      tell("Checking this PR. Try again in a moment.")
    end
    return
  end
  busy[url] = true
  github.read(url, function(item, err)
    busy[url] = nil
    if not item then
      if mode ~= "poll" then
        tell(err, vim.log.levels.WARN)
      end
      return
    end
    if vim.g.yggdrasil_reviews ~= false then
      handle(item, mode)
    end
  end)
end

--- Starts the skill from a direct review request. GitHub opens only on the normal action.
---@param url string
---@param browse boolean
---@param place? { id: string, title: string } opens Claude in a tab of its own instead of the panel
function M.open(url, browse, place)
  last = url
  places[url] = place
  read(url, "open")
  if browse then
    vim.ui.open(url)
  end
end

--- Reconciles a missed decision from GitHub, including after restarting Neovim.
---@param url string
function M.retry(url)
  local target = url ~= "" and url or last
  if not target then
    return tell("Use :ReviewSync <GitHub PR URL>")
  end
  read(target, "manual")
end

--- Polls only recently opened PRs while the editor has focus.
function M.poll()
  local cfg = vim.g.yggdrasil_jira
  if
    cfg == false
    or (type(cfg) == "table" and cfg.review_sync == false)
    or vim.g.yggdrasil_reviews == false
  then
    return
  end
  for url, entry in pairs(pending) do
    if os.time() - entry.at > 7200 then
      pending[url] = nil
    elseif not entry.checked or os.time() - entry.checked >= 10 then
      entry.checked = os.time()
      read(url, "poll")
    end
  end
end

return M
