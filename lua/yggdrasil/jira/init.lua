-- Cached Jira work feeds the HUD; no HTTP request runs while drawing it.
local M = {}
local actions = require("yggdrasil.jira.actions")
local issues, checked, running, problem, fetched
local discovered, helper_text
local TTL = 5 * 60
local state_file = vim.fn.stdpath("state") .. "/yggdrasil_jira_projects.json"

--- Resolves the Jira Cloud connection shared by the queue and PR reviews.
---@return table?
function M.connection()
  if vim.g.yggdrasil_jira == false then
    return
  end
  if not discovered then
    discovered = true
    local path = vim.fn.expand("~/.claude/skills/ticket-analyze/scripts/jira_rest.sh")
    local ok, lines = pcall(vim.fn.readfile, path)
    helper_text = ok and table.concat(lines, "\n") or nil
  end
  return actions.connection(
    type(vim.g.yggdrasil_jira) == "table" and vim.g.yggdrasil_jira or {},
    helper_text
  )
end

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilJiraChanged", modeline = false })
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

--- Refreshes assigned work asynchronously, retaining the last successful snapshot on failure.
---@param force? boolean
function M.refresh(force)
  local cfg = M.connection()
  if not cfg or running or (not force and checked and os.time() - checked < TTL) then
    return
  end
  if vim.fn.has("mac") == 0 or vim.fn.executable("curl") == 0 then
    return
  end
  running, checked = true, os.time()
  changed()
  require("yggdrasil.jira.client").fetch(cfg, function(value, err)
    running, problem = false, err
    if value then
      issues, fetched = value, os.time()
    end
    changed()
  end)
end

--- The assigned issues from the last answer, nil before the first one.
---@return table[]|nil
function M.list()
  return issues
end

--- When the last answer arrived, nil before the first one.
---@return integer|nil epoch
function M.fetched()
  return fetched
end

--- Opens an issue in the browser.
---@param key string
function M.browse(key)
  local cfg = M.connection()
  if cfg then
    vim.ui.open(cfg.site .. "/browse/" .. key)
  end
end

local function mappings()
  return require("yggdrasil.utils").read_json_state(state_file) or {}
end

local function visit(dir, ready, sign)
  if ready and dir == require("yggdrasil.git").repo() then
    return ready(dir)
  end
  require("yggdrasil.repos").open(dir, nil, sign, ready)
end

-- asks for a repository and remembers it under a project or a ticket
local function choose(name, prompt, clones, ready)
  vim.ui.select(clones, { prompt = prompt }, function(choice)
    if not choice then
      return
    end
    require("yggdrasil.state").update(state_file, function(saved)
      saved = saved or {}
      saved[name] = choice
      return saved
    end, function(ok)
      if ok then
        visit(choice, ready)
      end
    end)
  end)
end

local function existing(path)
  local dir = path and vim.fn.expand(path)
  return dir and require("yggdrasil.repos").is_repo(dir) and dir or nil
end

--- Opens a mapped repository with its session, asking once when the Jira project is new.
---@param project string
---@param ready? fun(dir: string)
function M.project(project, ready)
  local cfg = M.connection() or {}
  local dir = existing((cfg.projects or {})[project] or mappings()[project])
  if dir then
    return visit(dir, ready)
  end
  local clones = require("yggdrasil.repos").list()
  choose(project, "Repository for Jira project " .. project, clones, ready)
end

--- Opens the repository a ticket is worked in, asking once per ticket when nothing names it.
---@param key string
---@param ready? fun(dir: string)
---@param fresh? boolean its analysis just ended, so what it wrote in the ticket is read again
function M.ticket(key, ready, fresh)
  local project = key:match("^([%w_]+)%-")
  local cfg = M.connection()
  local saved = mappings()
  local opts = { chosen = saved[key], connection = cfg, fresh = fresh }
  require("yggdrasil.jira.route").find(key, opts, function(dir)
    dir = dir or existing(((cfg or {}).projects or {})[project])
    if dir then
      return visit(dir, ready, ready and key)
    end
    local clones = require("yggdrasil.jira.actions.route").offer(
      require("yggdrasil.repos").list(),
      existing(saved[project])
    )
    choose(key, "Repository for " .. key, clones, ready)
  end)
end

--- Opens assigned issues with repository travel, browser access and an explicit refresh key.
function M.open()
  M.refresh()
  require("yggdrasil.jira.panel").open(issues, {
    running = running,
    error = problem,
    fetched = fetched,
    project = M.project,
    ticket = M.ticket,
    take = function(issue)
      local queue = package.loaded["yggdrasil.queue"]
      if queue and queue.enabled() then
        return queue.take(issue)
      end
      M.ticket(issue.key)
    end,
    snapshot = function()
      return issues, { running = running, error = problem, fetched = fetched }
    end,
    refresh = function()
      M.refresh(true)
    end,
    browse = function(issue)
      M.browse(issue.key)
    end,
  })
end

--- Returns cached metrics only, including a visible stale or error state.
---@return table?
function M.hub_item()
  if not M.connection() then
    return
  end
  local counts = actions.metrics(issues or {}, os.date("%Y-%m-%d") --[[@as string]])
  local desc = issues
      and ("%d pending · %d active · %d overdue"):format(
        counts.pending,
        counts.active,
        counts.overdue
      )
    or "Open to load assigned work"
  if problem then
    desc = desc .. " · refresh failed"
  elseif running then
    desc = desc .. " · refreshing"
  end
  return {
    icon = "󰓎",
    name = "Jira",
    slot = "Jira",
    count = issues and counts.pending or nil,
    desc = desc,
    use = M.open,
    check = function()
      return { "Jira", "", desc, problem or "Enter opens assigned work" }
    end,
  }
end

--- Registers Jira and schedules lazy refreshes after focus returns to the editor.
function M.setup()
  vim.api.nvim_create_user_command("Jira", function(cmd)
    if cmd.bang then
      M.refresh(true)
    end
    M.open()
  end, { bang = true, desc = "Assigned Jira work and project shortcuts" })
  local group = vim.api.nvim_create_augroup("YggJira", { clear = true })
  vim.api.nvim_create_autocmd({ "FocusGained", "VimEnter" }, {
    group = group,
    callback = function()
      if #vim.api.nvim_list_uis() > 0 then
        vim.schedule(M.refresh)
      end
    end,
  })
end

return M
