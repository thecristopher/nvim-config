-- Compare resolved plugin specs, lock entries and Git HEAD without fetching anything.
local M = {}

local function sha(value)
  return type(value) == "string" and #value == 40 and value:match("^[a-f0-9]+$") ~= nil
end

--- Reads detached HEAD, a loose ref or a packed ref in an installed plugin.
---@param read fun(path: string): string?
---@return string?
function M.head(read)
  local head = read("HEAD")
  if not head then
    return nil
  end
  head = vim.trim(head)
  if sha(head) then
    return head
  end
  local ref = head:match("^ref: (refs/[%w_./-]+)$")
  if not ref or ref:find("..", 1, true) then
    return nil
  end
  local loose = read(ref)
  if loose and sha(vim.trim(loose)) then
    return vim.trim(loose)
  end
  for _, line in ipairs(vim.split(read("packed-refs") or "", "\n", { plain = true })) do
    local commit, name = line:match("^([a-f0-9]+) (%S+)$")
    if name == ref and sha(commit) then
      return commit
    end
  end
end

--- Returns independent rows for configured and orphan lock entries.
---@param plugins table<string, table>
---@param lock table
---@param head fun(plugin: table): string?
---@return table[]
function M.rows(plugins, lock, head)
  local rows = {}
  for name, plugin in pairs(plugins) do
    local entry = lock[name]
    local pin = type(entry) == "table" and entry.commit
    local installed = plugin._ and plugin._.installed
    local actual = installed and head(plugin) or nil
    local status
    if not installed then
      status = "not installed"
    elseif plugin._ and plugin._.is_local then
      status = "local"
    elseif not sha(pin) then
      status = "unpinned"
    elseif not actual then
      status = "unreadable HEAD"
    else
      status = actual == pin and "matched" or "drift"
    end
    table.insert(rows, {
      name = name,
      status = status,
      pin = sha(pin) and pin or nil,
      actual = actual,
      loaded = plugin._ and plugin._.loaded ~= nil,
    })
  end
  for name, entry in pairs(lock) do
    if not plugins[name] then
      table.insert(rows, {
        name = name,
        status = "lock only",
        pin = type(entry) == "table" and sha(entry.commit) and entry.commit or nil,
      })
    end
  end
  table.sort(rows, function(a, b)
    return a.name < b.name
  end)
  return rows
end

return M
