-- How each platform puts a PNG on the clipboard. Pure logic, yggdrasil/snapshot runs the command.
local M = {}

---@class YggdrasilImageCopy
---@field command string[]
---@field env? table<string, string>
---@field reads_png? boolean the command takes the image on stdin

-- the path travels in the environment, so nothing in a file name can become PowerShell code
local POWERSHELL = table.concat({
  "$ErrorActionPreference = 'Stop'",
  "Add-Type -AssemblyName System.Windows.Forms, System.Drawing",
  "$image = [System.Drawing.Image]::FromFile($env:YGGDRASIL_SNAPSHOT)",
  "[System.Windows.Forms.Clipboard]::SetImage($image)",
}, "; ")

local function powershell(env)
  return {
    command = { "powershell.exe", "-NoProfile", "-NonInteractive", "-STA", "-Command", POWERSHELL },
    env = env,
  }
end

-- WSLENV shares the variable with Windows and its /p flag translates the path on the way
local function shared_with_windows(wslenv)
  local shared = "YGGDRASIL_SNAPSHOT/p"
  if not wslenv or wslenv == "" then
    return shared
  end
  return wslenv .. ":" .. shared
end

--- The command that copies a PNG, nil when nothing here can.
---@param png string path
---@param platform YggdrasilPlatform
---@param has fun(bin: string): boolean
---@param env table<string, string|nil>
---@return YggdrasilImageCopy|nil
function M.copy(png, platform, has, env)
  if platform == "mac" then
    local script = ('set the clipboard to (read (POSIX file "%s") as «class PNGf»)'):format(png)
    return { command = { "osascript", "-e", script } }
  end
  if platform == "windows" and has("powershell.exe") then
    return powershell({ YGGDRASIL_SNAPSHOT = png })
  end
  if platform == "wsl" and has("powershell.exe") then
    return powershell({
      YGGDRASIL_SNAPSHOT = png,
      WSLENV = shared_with_windows(env.WSLENV),
    })
  end
  if env.WAYLAND_DISPLAY and env.WAYLAND_DISPLAY ~= "" and has("wl-copy") then
    return { command = { "wl-copy", "--type", "image/png" }, reads_png = true }
  end
  return nil
end

--- What to say once the PNG is on disk.
---@param path string
---@param wanted boolean whether it had to be copied
---@param copied boolean
---@param platform YggdrasilPlatform
---@return string
function M.saved_message(path, wanted, copied, platform)
  if copied then
    return ("Saved %s, copied to the clipboard"):format(path)
  end
  if wanted and platform ~= "mac" then
    return ("Saved %s, not copied to the clipboard"):format(path)
  end
  return "Saved " .. path
end

return M
