-- A session local view of agent activity. It does not approve, submit or apply anything.
local M = {}
local actions = require("yggdrasil.agents.actions")
local history = {}

local function note(entry)
  if not entry then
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

local function lines()
  local rows = { "  Recent observations · last known, not a live guarantee", "" }
  for _, entry in ipairs(history) do
    table.insert(
      rows,
      ("  %s · %s · %s [%s]"):format(entry.provider, entry.label, entry.status, entry.source)
    )
  end
  if #history == 0 then
    table.insert(rows, "  No agent activity observed in this session.")
  end
  return rows
end

--- Opens the shared agent history without contacting either provider.
function M.open()
  require("yggdrasil.ui.panel").open({
    title = "Agents",
    lines = lines(),
    width = 92,
    footer = "r refresh   q close",
    keys = {
      r = function(_, close)
        close()
        M.open()
      end,
    },
  })
end

--- Provides a cached summary for the Today tab.
---@return table?
function M.hub_item()
  local latest = history[1]
  if not latest then
    return
  end
  return {
    icon = "󰚩",
    name = "Agent Activity",
    slot = "Operations",
    desc = ("%s · %s [%s]"):format(latest.provider, latest.status, latest.source),
    check = lines,
    use = M.open,
  }
end

--- Observes existing hook and marker events without replacing their consumers.
function M.setup()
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
  vim.api.nvim_create_user_command("YggAgents", M.open, { desc = "Inspect agent activity" })
end

return M
