-- Stable payloads for engine events. Other User autocmds keep their own contracts.
local M = {}

local contracts = {
  Committed = { root = "string", branch = "string" },
  CommitSettled = { root = "string", branch = "string" },
  Published = { root = "string", branch = "string", head = "string" },
  TrialPassed = { root = "string" },
  TrialFailed = { root = "string" },
  SpiritApplied = { root = "string", branch = "string", changes = "number" },
  PromptPrepared = { provider = "string" },
  Reaction = { character = "string", face = "string", moment = "string", line = "string" },
  SkillResult = { run = "string", skill = "string", status = "string", provider = "string" },
  TodayChanged = {},
  DeferredReady = {},
  SettingsChanged = {},
}

--- Returns a copy of the public event contracts.
---@return table<string, table<string, string>>
function M.contracts()
  return vim.deepcopy(contracts)
end

--- Checks the required fields of a known event, allowing additional fields.
---@param name string
---@param data any
---@return boolean, string?
function M.validate(name, data)
  local fields = contracts[name]
  if not fields then
    return false, "Unknown engine event: " .. name
  end
  if type(data) ~= "table" then
    return false, name .. " requires a table"
  end
  for field, expected in pairs(fields) do
    if type(data[field]) ~= expected then
      return false, name .. "." .. field .. " must be " .. expected
    end
  end
  return true
end

--- Subscribes to a documented event and returns an idempotent unsubscribe function.
---@param name string
---@param callback fun(data: table)
---@return fun()
function M.subscribe(name, callback)
  assert(contracts[name], "Unknown engine event: " .. name)
  local id = vim.api.nvim_create_autocmd("User", {
    pattern = "Yggdrasil" .. name,
    callback = function(ev)
      local data = ev.data
      if data == nil and not next(contracts[name]) then
        data = {}
      end
      if M.validate(name, data) then
        local ok, err = pcall(callback, vim.deepcopy(data))
        if not ok then
          vim.schedule(function()
            vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Engine" })
          end)
        end
      end
    end,
  })
  return function()
    pcall(vim.api.nvim_del_autocmd, id)
  end
end

return M
