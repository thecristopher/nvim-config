-- macOS notifications for Claude's work while you look elsewhere: which moments are worth one,
-- whether you are already looking at a terminal, and the terminal-notifier command. Pure logic only.
local M = {}

-- the moments worth calling you back for, with what happened in a few words
M.WORTH = {
  claude_wrapped = "Claude finished",
  claude_failed = "Claude failed",
  claude_waiting = "Claude needs you",
  claude_tests_passed = "Tests passed",
  claude_tests_failed = "Tests failed",
  claude_pr_opened = "PR opened",
}

--- The page a moment opens in the browser instead of a note: the PR Claude just opened, nil for
--- any other moment or a PR without its address.
---@param found { moment: string, vars?: table<string, string> }
---@return string|nil url
function M.page_for(found)
  if found.moment ~= "claude_pr_opened" then
    return nil
  end
  local url = (found.vars or {}).url
  return type(url) == "string" and url:match("^https://") and url or nil
end

-- with one of these in front you are already looking at Claude, so nothing is posted
M.TERMINALS = {
  ["com.mitchellh.ghostty"] = true,
  ["com.googlecode.iterm2"] = true,
  ["com.apple.Terminal"] = true,
  ["net.kovidgoyal.kitty"] = true,
  ["com.github.wez.wezterm"] = true,
  ["com.neovide.neovide"] = true,
}

-- the app a click brings back, from $TERM_PROGRAM
M.APPS = {
  ghostty = "com.mitchellh.ghostty",
  ["iTerm.app"] = "com.googlecode.iterm2",
  Apple_Terminal = "com.apple.Terminal",
  WezTerm = "com.github.wez.wezterm",
}
M.DEFAULT_APP = "com.mitchellh.ghostty"

---@class YggDesktopNote
---@field title string
---@field subtitle? string
---@field message string
---@field group string notifications in one group replace each other
---@field activate string bundle id a click brings to the front
---@field image? string absolute path of a picture shown beside the text

--- The bundle id `lsappinfo info -only bundleid` printed, nil when it printed none.
---@param stdout string|nil
---@return string|nil
function M.bundle_of(stdout)
  return (stdout or ""):match('"CFBundleIdentifier"="([^"]+)"')
end

--- Whether the app in front is a terminal, so you are already watching.
---@param bundle string|nil
---@return boolean
function M.watching(bundle)
  return bundle ~= nil and M.TERMINALS[bundle] == true
end

--- The app a click on the notification brings back.
---@param term_program string|nil
---@return string
function M.app_for(term_program)
  return M.APPS[term_program or ""] or M.DEFAULT_APP
end

--- What happened and where, like "Claude finished · nvim-config".
---@param moment string
---@param cwd string|nil the folder Claude works in
---@return string
function M.subtitle(moment, cwd)
  local what = M.WORTH[moment] or moment
  local repo = cwd and vim.fs.basename(cwd) or ""
  if repo == "" then
    return what
  end
  return ("%s · %s"):format(what, repo)
end

--- One group per Claude session, so a new word replaces the last one instead of piling up.
---@param session_id string|nil
---@return string
function M.group(session_id)
  return "yggdrasil-claude-" .. (session_id or "any")
end

-- terminal-notifier reads a leading bracket or hyphen as its own syntax
local function safe(text)
  if text:match("^[%[%-]") then
    return "\\" .. text
  end
  return text
end

--- The terminal-notifier command for a note, silent since the hook already plays the voice or
--- the sound.
---@param note YggDesktopNote
---@return string[]
function M.command(note)
  local cmd = {
    "terminal-notifier",
    "-title",
    safe(note.title),
    "-message",
    safe(note.message),
    "-group",
    note.group,
    "-activate",
    note.activate,
  }
  if note.subtitle then
    vim.list_extend(cmd, { "-subtitle", safe(note.subtitle) })
  end
  if note.image then
    vim.list_extend(cmd, { "-contentImage", note.image })
  end
  return cmd
end

---@class YggDesktopDiagnosis
---@field authorization? string denied, authorized, provisional or unknown
---@field alerts? string enabled or disabled

--- What `terminal-notifier -diagnose` says macOS allows, without posting anything.
---@param stdout string|nil
---@return YggDesktopDiagnosis
function M.diagnosis(stdout)
  local text = stdout or ""
  return {
    authorization = text:match("authorization%s+(%S+)"),
    alerts = text:match("alerts%s+(%S+)"),
  }
end

local ALLOWED = { authorized = true, provisional = true }
local SETTINGS = "System Settings > Notifications > terminal-notifier, Allow notifications"

--- How :checkhealth reports macOS's permission: the level, what it means and what to do about it.
---@param diagnosis YggDesktopDiagnosis
---@return "ok"|"warn"|"info" level
---@return string message
---@return string|nil advice
function M.verdict(diagnosis)
  if diagnosis.authorization == "denied" then
    return "warn",
      "macOS has notifications turned off for terminal-notifier, so none show",
      SETTINGS
  end
  if not ALLOWED[diagnosis.authorization] then
    return "info", "macOS has not been asked yet, the first note asks for permission", nil
  end
  if diagnosis.alerts == "disabled" then
    return "warn", "terminal-notifier may post, but its alerts are hidden", SETTINGS
  end
  return "ok", "macOS lets terminal-notifier post", nil
end

return M
