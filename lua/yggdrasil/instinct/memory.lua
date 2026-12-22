--- Stores a profile and bounded command counters shared by editor sessions.
local M = {}
local file = vim.fn.stdpath("state") .. "/yggdrasil_instinct.json"
local actions = require("yggdrasil.instinct.actions")
local pending = {}
local saved = require("yggdrasil.utils").read_json_state(file) or {}
M.profile = vim.tbl_contains(actions.profiles, saved.profile) and saved.profile or "experienced"
M.counts = {}
local allowed = {
  "y",
  "d",
  "BS",
  "Ctrl-C",
  "Ctrl-X",
  "Ctrl-V",
  "p",
  "P",
  "u",
  "K",
  "F2",
  "F12",
  "⇧F12",
  "␣ w",
  "␣ gd",
  "␣ aos",
  "Esc ciw",
  "10j",
  "10k",
}
for _, key in ipairs(allowed) do
  local count = type(saved.counts) == "table" and saved.counts[key]
  M.counts[key] = type(count) == "number" and math.min(50, math.max(0, count)) or 0
end

--- Counts only recognized actions and never stores raw input.
---@param key string
function M.record(key)
  if not M.counts[key] or M.counts[key] >= 50 then
    return
  end
  M.counts[key] = M.counts[key] + 1
  pending[key] = (pending[key] or 0) + 1
end

--- Merges this session's increments under the existing state lock.
---@param choice? string
function M.flush(choice)
  if not choice and not next(pending) then
    return
  end
  local delta = pending
  pending = {}
  if choice == "reset" then
    for _, key in ipairs(allowed) do
      M.counts[key] = 0
    end
  elseif choice then
    M.profile = choice
  end
  require("yggdrasil.state").update(file, function(prior)
    local counts = {}
    for _, key in ipairs(allowed) do
      local value = type(prior.counts) == "table" and prior.counts[key]
      local before = type(value) == "number" and value or 0
      counts[key] = choice == "reset" and 0 or math.min(50, before + (delta[key] or 0))
    end
    local profile = choice and choice ~= "reset" and choice or prior.profile
    return { profile = profile or M.profile, counts = counts }
  end, function(ok)
    if not ok and choice then
      vim.notify(
        "Instinct settings could not be saved",
        vim.log.levels.WARN,
        { title = "Shortcuts" }
      )
    end
  end)
end
return M
