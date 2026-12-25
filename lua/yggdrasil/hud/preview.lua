--- Share work between repeated requests and discard replies from a previous selection.
local M = {}
local cache = {}
local serial = 0

--- Drop pending previews after leaving the HUD or changing repository state.
function M.clear()
  cache = {}
  serial = serial + 1
end

--- Resolve a preview, keeping at most one listener per Git command.
---@param root string
---@param args string[]
---@param done fun(lines: string[])
function M.read(root, args, done)
  local key = vim.json.encode({ root, args })
  local entry = cache[key]
  if entry and entry.wait then
    entry.wait = done
    return
  end
  if entry and vim.uv.now() - entry.at < 3000 then
    return done(vim.deepcopy(entry.lines))
  end
  entry = { wait = done }
  cache[key] = entry
  require("yggdrasil.hud.background").git(root, args, function(lines, ok)
    if cache[key] ~= entry then
      return
    end
    local reply = entry.wait
    entry.wait = nil
    if ok then
      entry.lines, entry.at = lines, vim.uv.now()
    else
      cache[key] = nil
    end
    reply(ok and vim.deepcopy(lines) or { "Git preview unavailable." })
  end)
end

--- Deliver synchronous details or a continuation from an asynchronous item.
---@param result any
---@param render fun(lines: string[])
function M.show(result, render)
  serial = serial + 1
  local request = serial
  if type(result) == "function" then
    result(function(lines)
      if request == serial then
        render(lines)
      end
    end)
  elseif type(result) == "table" then
    render(result)
  end
end
return M
