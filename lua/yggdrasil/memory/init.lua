-- What the editor has to remember between sessions, in Campaign's database, each thing with its own
-- time to live (`spaces.lua`). Reading is instant from a copy kept here. A change shows at once and is
-- applied again over the newest value when another editor wrote first, so none is ever lost.
local spaces = require("yggdrasil.memory.spaces")

local M = {}

---@class MemoryChange
---@field change fun(value: any): any the new value, nil removes it and false leaves it. It may run again
---@field done? fun(value: any)
---@field put? boolean it does not depend on what was there

---@class MemoryEntry
---@field value any what the database has
---@field seen any the same with the changes on their way
---@field rev integer 0 when the database has nothing
---@field waiting MemoryChange[]
---@field busy? boolean
---@field tries? integer times in a row the database was busy
---@field again? fun() asks again right now, set while it waits to

---@type table<string, table<string, MemoryEntry>>
local entries = {}
---@type (fun())[]|nil
local asking

local function request(args, done, fail)
  require("yggdrasil.campaign.store").request(nil, args, done, fail)
end

local function changed()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTodayChanged", modeline = false })
end

local function decode(text)
  if type(text) ~= "string" then
    return nil
  end
  return vim.json.decode(text, { luanil = { object = true, array = true } })
end

local function entry_of(space, key)
  entries[space] = entries[space] or {}
  local entry = entries[space][key]
  if not entry then
    entry = { rev = 0, waiting = {} }
    entries[space][key] = entry
  end
  return entry
end

local function replay(entry)
  local value = entry.value
  for _, ask in ipairs(entry.waiting) do
    local after = ask.change(vim.deepcopy(value))
    if after ~= false then
      value = after
    end
  end
  entry.seen = value
end

local work

-- a busy database gets another try, a little later each time
local RETRY_MS = 1000
local RETRY_MAX_MS = 30000

local function retry(space, key, entry)
  entry.tries = (entry.tries or 0) + 1
  if entry.tries == 1 then
    vim.notify(
      "The database is busy, your change is kept and tried again",
      vim.log.levels.INFO,
      { title = "Memory", id = "yggdrasil_memory" }
    )
  end
  local function again()
    if entry.again ~= again then
      return
    end
    entry.again, entry.busy = nil, nil
    work(space, key, entry)
  end
  entry.again = again
  vim.defer_fn(again, math.min(RETRY_MS * 2 ^ (entry.tries - 1), RETRY_MAX_MS))
end

local function finish(space, key, entry, value)
  local ask = table.remove(entry.waiting, 1)
  entry.busy, entry.tries = nil, nil
  replay(entry)
  if ask.done then
    ask.done(vim.deepcopy(value))
  end
  work(space, key, entry)
end

-- one change of a thing at a time, each over what the last one left
function work(space, key, entry)
  local ask = entry.waiting[1]
  if entry.busy or not ask then
    return
  end
  entry.busy = true
  local value = ask.change(vim.deepcopy(entry.value))
  if value == false then
    return finish(space, key, entry, nil)
  end
  request({
    op = "remember",
    space = space,
    key = key,
    rev = entry.rev,
    value = value ~= nil and vim.json.encode(value) or nil,
    days = value ~= nil and spaces.days(space, value) or nil,
  }, function(reply)
    entry.rev = reply.rev
    if reply.kept then
      entry.value = value
      return finish(space, key, entry, value)
    end
    entry.value, entry.busy = decode(reply.value), nil
    replay(entry)
    work(space, key, entry)
  end, function(busy)
    if busy then
      retry(space, key, entry)
      return require("yggdrasil.campaign.store").RETRYING
    end
    finish(space, key, entry, nil)
  end)
end

local function add(space, key, ask)
  local entry = entry_of(space, key)
  local after = ask.change(vim.deepcopy(entry.seen))
  if after == false then
    return ask.done and ask.done(nil)
  end
  entry.seen = after
  local last = entry.waiting[#entry.waiting]
  -- writing fast leaves one save on its way and one waiting, whatever the number of keys
  if ask.put and last and last.put and #entry.waiting > 1 then
    entry.waiting[#entry.waiting] = ask
  else
    table.insert(entry.waiting, ask)
  end
  work(space, key, entry)
end

--- Everything a space holds, by key.
---@param space string
---@return table<string, any>
function M.all(space)
  local found = {}
  for key, entry in pairs(entries[space] or {}) do
    if entry.seen ~= nil then
      found[key] = vim.deepcopy(entry.seen)
    end
  end
  return found
end

---@param space string
---@param key string
---@return any
function M.get(space, key)
  local entry = (entries[space] or {})[key]
  return entry and vim.deepcopy(entry.seen)
end

--- Changes one thing over whatever any editor left in it.
---@param space string
---@param key string
---@param change fun(value: any): any the new value, nil removes it and false leaves it. It may run again
---@param done? fun(value: any) told what the database took, nil when it took nothing
function M.update(space, key, change, done)
  add(space, key, { change = change, done = done })
end

--- Writes one thing, or removes it with nil.
---@param space string
---@param key string
---@param value any
function M.put(space, key, value)
  add(space, key, {
    put = true,
    change = function()
      return value
    end,
  })
end

-- a thing with changes on its way hears about the others when it is written
local function take(rows)
  local fresh, moved = {}, false
  for _, row in ipairs(rows) do
    local entry = entry_of(row.space, row.key)
    fresh[entry] = true
    if #entry.waiting == 0 and entry.rev ~= row.rev then
      entry.value, entry.rev, moved = decode(row.value), row.rev, true
      entry.seen = entry.value
    end
  end
  for _, space in pairs(entries) do
    for key, entry in pairs(space) do
      if not fresh[entry] and #entry.waiting == 0 then
        moved = moved or entry.seen ~= nil
        space[key] = nil
      end
    end
  end
  return moved
end

--- Reads what other editors changed.
---@param done? fun()
function M.refresh(done)
  if asking then
    table.insert(asking, done or function() end)
    return
  end
  asking = { done }
  local function answer()
    local told = asking or {}
    asking = nil
    for _, tell in ipairs(told) do
      tell()
    end
  end
  request({ op = "recall" }, function(reply)
    if take(reply.rows) then
      changed()
    end
    answer()
  end, answer)
end

-- nvim is closing: what waited for a busy database gets its last chance now
local function leave()
  for _, space in pairs(entries) do
    for _, entry in pairs(space) do
      if entry.again then
        entry.again()
      end
    end
  end
  require("yggdrasil.campaign.store").drain()
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_memory", { clear = true })
  require("yggdrasil.memory.legacy").move(request, function()
    M.refresh()
  end)
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      M.refresh()
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = leave,
  })
end

return M
