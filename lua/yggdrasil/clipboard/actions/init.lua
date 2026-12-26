-- Picks the clipboard tool WSL uses and builds the provider nvim takes in g:clipboard. Pure logic.
local M = {}

---@alias YggdrasilClipboardTool "win32yank"|"wl-copy"|"xclip"|"osc52"

-- the same commands nvim's own providers run, spelled out since 0.11 takes no provider by name
local COMMANDS = {
  win32yank = {
    copy = { "win32yank.exe", "-i", "--crlf" },
    paste = { "win32yank.exe", "-o", "--lf" },
  },
  ["wl-copy"] = {
    copy = { "wl-copy", "--type", "text/plain" },
    paste = { "wl-paste", "--no-newline" },
  },
  xclip = {
    copy = { "xclip", "-quiet", "-i", "-selection", "clipboard" },
    paste = { "xclip", "-o", "-selection", "clipboard" },
  },
}

local function is_set(value)
  return value ~= nil and value ~= ""
end

--- The first clipboard tool that can work here, OSC 52 when there is none.
---@param has fun(bin: string): boolean
---@param env table<string, string|nil>
---@return YggdrasilClipboardTool
function M.choose(has, env)
  if has("win32yank.exe") then
    return "win32yank"
  end
  if is_set(env.WAYLAND_DISPLAY) and has("wl-copy") and has("wl-paste") then
    return "wl-copy"
  end
  if is_set(env.DISPLAY) and has("xclip") then
    return "xclip"
  end
  return "osc52"
end

-- pasting gives back the last copy made here: asking the terminal can block for seconds
local function osc52(copy)
  local last = { { "" }, "v" }
  local function remember(lines, regtype)
    last = { lines, regtype }
    copy(lines)
  end
  local function recall()
    return last
  end
  return {
    name = "OSC 52, copy only",
    copy = { ["+"] = remember, ["*"] = remember },
    paste = { ["+"] = recall, ["*"] = recall },
  }
end

--- Builds the g:clipboard provider of a tool.
---@param tool YggdrasilClipboardTool
---@param osc52_copy fun(lines: string[]) sends the text to the terminal, only used by osc52
---@return table
function M.provider(tool, osc52_copy)
  local commands = COMMANDS[tool]
  if not commands then
    return osc52(osc52_copy)
  end
  return {
    name = tool,
    copy = { ["+"] = commands.copy, ["*"] = commands.copy },
    paste = { ["+"] = commands.paste, ["*"] = commands.paste },
    cache_enabled = 1,
  }
end

return M
