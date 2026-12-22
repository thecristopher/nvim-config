-- A session local view of agent activity. It does not approve, submit or apply anything.
local M = {}
local actions = require("yggdrasil.agents.actions")
local history = {}
local active = false
local windows = {}

local function note(entry)
  if not active or not entry then
    return
  end
  history = actions.record(history, entry, 40)
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

--- Returns a snapshot of the latest observations, newest first.
---@return table[]
function M.history()
  return vim.deepcopy(history)
end

--- Records a visible terminal lifecycle independently of reported work.
---@param provider string
---@param buf integer
---@param opened boolean
function M.terminal(provider, buf, opened)
  note({
    key = provider .. ":terminal:" .. buf,
    provider = provider,
    label = "Terminal " .. buf,
    status = opened and "terminal opened" or "terminal closed",
    source = "editor",
  })
end

local function lines(filter)
  local visible = actions.filter(history, filter or "all")
  local rows = {
    ("  %d of %d latest observations · last known, not a live guarantee"):format(
      #visible,
      #history
    ),
    "",
  }
  for _, entry in ipairs(visible) do
    table.insert(
      rows,
      ("  %s · %s · %s [%s]"):format(entry.provider, entry.label, entry.status, entry.source)
    )
  end
  if #visible == 0 then
    table.insert(rows, "  No matching agent observations in this session.")
  end
  return rows
end

--- Opens the shared agent history without contacting either provider.
function M.open(filter)
  if not active then
    return
  end
  filter = filter or "all"
  if not vim.tbl_contains(actions.FILTERS, filter) then
    return vim.notify(
      "Choose all, claude, codex, reported or attention",
      vim.log.levels.WARN,
      { title = "Agents" }
    )
  end
  local win = require("yggdrasil.ui.panel").open({
    title = "Agents · " .. filter,
    lines = lines(filter),
    width = 92,
    footer = "f filter   r refresh   q close",
    keys = {
      r = function(_, close)
        close()
        M.open(filter)
      end,
      f = function(_, close)
        close()
        vim.ui.select(actions.FILTERS, { prompt = "Agent observations" }, function(choice)
          if choice then
            M.open(choice)
          end
        end)
      end,
    },
  })
  for existing in pairs(windows) do
    if not vim.api.nvim_win_is_valid(existing) then
      windows[existing] = nil
    end
  end
  windows[win] = true
end

--- Provides a cached summary for the Today tab.
---@return table?
function M.hub_item()
  local latest = active and history[1]
  if not latest then
    return
  end
  return {
    icon = "󰚩",
    name = "Agent Activity",
    slot = "Operations",
    desc = ("%s · %s [%s]"):format(latest.provider, latest.status, latest.source),
    check = function()
      return lines("all")
    end,
    use = function()
      M.open("all")
    end,
  }
end

--- Observes existing hook and marker events without replacing their consumers.
function M.setup()
  active = true
  local group = vim.api.nvim_create_augroup("yggdrasil_agents", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilClaude",
    callback = function(ev)
      note(actions.claude(ev.data and ev.data.event))
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilSkillResult",
    callback = function(ev)
      note(actions.result(ev.data))
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilPromptPrepared",
    callback = function(ev)
      local provider = ev.data and ev.data.provider
      if provider == "Claude" or provider == "Codex" then
        note({
          key = "prompt:" .. provider,
          provider = provider,
          label = "Workbench",
          status = "draft prepared",
          source = "editor",
        })
      end
    end,
  })
  vim.api.nvim_create_user_command("YggAgents", function(opts)
    M.open(opts.args ~= "" and opts.args or "all")
  end, {
    nargs = "?",
    complete = function()
      return actions.FILTERS
    end,
    desc = "Inspect agent activity",
  })
end

function M.teardown()
  active = false
  vim.api.nvim_del_augroup_by_name("yggdrasil_agents")
  vim.api.nvim_del_user_command("YggAgents")
  for win in pairs(windows) do
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  end
  windows = {}
  history = {}
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

return M
