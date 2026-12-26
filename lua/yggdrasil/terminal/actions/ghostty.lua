-- What Ghostty needs on each system: where its included file lives, which settings it knows and how it
-- is told to reload. Pure logic only, yggdrasil/terminal runs it.
local M = {}

-- the first Ghostty that reloads on SIGUSR2. An older one has no handler, and the signal would close it
local FIRST_WITH_SIGNAL = { 1, 2 }

--- Where the file Ghostty includes lives.
---@param platform YggdrasilPlatform
---@param env table<string, string|nil>
---@return string
function M.file(platform, env)
  local config = platform ~= "mac" and env.XDG_CONFIG_HOME or ""
  if config == "" or config == nil then
    config = vim.fs.joinpath(env.HOME or "", ".config")
  end
  return vim.fs.joinpath(config, "ghostty", "yggdrasil")
end

--- Tells whether Ghostty can be dressed here: on macOS through AppleScript, on Linux by signal.
---@param platform YggdrasilPlatform
---@param version string|nil TERM_PROGRAM_VERSION, like "1.2.3"
---@return boolean
function M.dressable(platform, version)
  if platform == "mac" then
    return true
  end
  if platform == "windows" then
    return false
  end
  local major, minor = (version or ""):match("^(%d+)%.(%d+)")
  major, minor = tonumber(major), tonumber(minor)
  if not major or not minor then
    return false
  end
  return major > FIRST_WITH_SIGNAL[1]
    or (major == FIRST_WITH_SIGNAL[1] and minor >= FIRST_WITH_SIGNAL[2])
end

--- The settings a system knows, without the Dock icon outside macOS.
---@param settings table<string, any>
---@param platform YggdrasilPlatform
---@return table<string, any>
function M.settings_for(settings, platform)
  if platform == "mac" then
    return settings
  end
  local known = {}
  for key, value in pairs(settings) do
    if not vim.startswith(key, "macos-") then
      known[key] = value
    end
  end
  return known
end

--- The Ghostty a process runs in, found by walking up its parents so no other one is ever signaled.
---@param listing string what `ps -eo pid=,ppid=,comm=` printed
---@param pid integer
---@return integer|nil
function M.owner(listing, pid)
  local processes = {}
  for line in listing:gmatch("[^\n]+") do
    local own, parent, name = line:match("^%s*(%d+)%s+(%d+)%s+(.-)%s*$")
    if own then
      processes[tonumber(own)] = { parent = tonumber(parent), name = vim.fs.basename(name) }
    end
  end
  local seen = {}
  local process = processes[pid]
  while process and not seen[process.parent] do
    local parent = process.parent
    seen[parent] = true
    process = processes[parent]
    if process and process.name:find("ghostty", 1, true) then
      return parent
    end
  end
  return nil
end

return M
