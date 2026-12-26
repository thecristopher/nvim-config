-- Where nvim runs, for the modules that shell out to something each system does its own way.
local M = {}

---@alias YggdrasilPlatform "mac"|"wsl"|"linux"|"windows"

--- Names the platform, telling WSL apart from any other Linux.
---@return YggdrasilPlatform
function M.name()
  if vim.fn.has("wsl") == 1 then
    return "wsl"
  end
  return require("yggdrasil.utils").platform()
end

--- Tells whether a program is on PATH.
---@param bin string
---@return boolean
function M.has(bin)
  return vim.fn.executable(bin) == 1
end

--- Tells whether language servers may ask nvim to watch files. macOS and Windows watch a whole tree
--- with one handle. On Linux nvim leaves it off by default: without inotifywait it opens a watcher
--- per folder.
---@param platform YggdrasilPlatform
---@param has fun(bin: string): boolean
---@return boolean
function M.watches_files(platform, has)
  if platform == "mac" or platform == "windows" then
    return true
  end
  return has("inotifywait")
end

return M
