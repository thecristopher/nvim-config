--- Local story beats. Only labels from the script can reach the writer.
local M = {}
local utils = require("yggdrasil.utils")
local repos = require("yggdrasil.repos")
local function path()
  return vim.fn.stdpath("state") .. "/yggdrasil_reactions.json"
end

local function context(role)
  local root = repos.root() or vim.fn.getcwd()
  local branch = repos.branch(root) or ""
  local ticket = branch:match("%u[%u%d]+%-%d+") or branch
  return vim.fn.sha256(table.concat({ role.franchise, role.character, root }, "\n")),
    vim.fn.sha256(ticket)
end

local function trim(data, now)
  local keys = vim.tbl_keys(data)
  table.sort(keys, function(a, b)
    return data[a].at > data[b].at
  end)
  for i, k in ipairs(keys) do
    if i > 48 or now - data[k].at > 30 * 86400 then
      data[k] = nil
    end
  end
end

--- Remember an authored moment or a known scene without recording its contents.
---@param role table
---@param moment string
function M.note(role, moment)
  if vim.g.yggdrasil_dialogue_memory == false or not role.region then
    return
  end
  if
    not role.takes[moment] and not require("yggdrasil.voice.studio.variants").seeds(role)[moment]
  then
    return
  end
  local key, thread = context(role)
  local now = os.time()
  require("yggdrasil.state").update(path(), function(data)
    local row = data[key] or { events = {} }
    table.insert(row.events, 1, { name = moment, thread = thread, at = now })
    row.events = vim.list_slice(row.events, 1, 32)
    row.at = now
    data[key] = row
    trim(data, now)
    return data
  end)
end

--- Recall this project across sessions and changes of affinity.
---@param role table
---@param seeds table
---@return string, table, string[]
function M.recall(role, seeds)
  if not role.region or vim.g.yggdrasil_dialogue_memory == false then
    return "", {}, {}
  end
  local key, thread = context(role)
  local row = (utils.read_json_state(path()) or {})[key] or {}
  local notes, scenes, recent = {}, {}, {}
  local now = os.time()
  for _, event in ipairs(row.events or {}) do
    local age = now - event.at
    if age >= 0 and age < 30 * 86400 then
      local where = event.thread == thread and "same task" or "another task"
      local when = math.floor(age / 86400)
      if role.takes[event.name] then
        if event.thread == thread and #recent < 8 then
          table.insert(recent, event.name)
        end
        table.insert(notes, ("%s (%s, %dd ago)"):format(event.name, where, when))
      elseif seeds[event.name] then
        if not scenes[event.name] and #notes < 10 then
          table.insert(
            notes,
            ("scripted exchange (%s, %dd ago): %s"):format(where, when, seeds[event.name])
          )
        end
        scenes[event.name] = true
      end
    end
  end
  if #notes == 0 then
    return "", scenes, recent
  end
  return "\nPast events in this project, newest first: "
    .. table.concat(notes, ", ")
    .. ". Let a repeated struggle or recovery inspire a private joke. Keep it reusable. Never invent an outcome or mention dates.",
    scenes,
    recent
end

--- Forget story context across all projects while preserving progression.
---@return boolean
function M.clear()
  return not vim.uv.fs_stat(path()) or vim.fn.delete(path()) == 0
end
return M
