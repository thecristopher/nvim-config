-- macOS notifications in the week's voice when Claude finishes, fails or needs you while you look
-- at another app: her name, her line, her portrait, and a click brings the terminal back.
-- Runs inside Claude Code's hook (yggdrasil/claude_ui/hook), so it works with or without nvim open.
local actions = require("yggdrasil.desktop.actions")

local M = {}

local PROBE_TIMEOUT_MS = 500

local function switched_off()
  if vim.g.yggdrasil_desktop == false then
    return true
  end
  local switches = require("yggdrasil.settings").state().switches or {}
  return switches.desktop == false
end

--- Whether this machine can post: macOS with terminal-notifier, and the switch on.
---@return boolean
function M.available()
  return vim.fn.has("mac") == 1
    and vim.fn.executable("terminal-notifier") == 1
    and vim.fn.executable("lsappinfo") == 1
    and not switched_off()
end

--- The bundle id of the app in front, nil when macOS did not say.
---@return string|nil
function M.front_app()
  local ok, result = pcall(function()
    return vim
      .system({ "sh", "-c", 'lsappinfo info -only bundleid "$(lsappinfo front)"' }, { text = true })
      :wait(PROBE_TIMEOUT_MS)
  end)
  return ok and actions.bundle_of(result.stdout) or nil
end

--- Posts a note without waiting for it.
---@param note YggDesktopNote
function M.post(note)
  pcall(vim.system, actions.command(note), { detach = true })
end

-- one of the studio's takes for the moment as it reads on screen, nil when her script has none
local function take_for(region, found)
  local takes = require("yggdrasil.voice.studio").written(region, found.moment, found.vars) or {}
  if #takes == 0 then
    return nil
  end
  return require("yggdrasil.voice.studio.actions").plain(takes[math.random(#takes)])
end

-- her line for the moment: the lore's written one, else a take from her script
local function line_for(region, found)
  local ok, line = pcall(require("yggdrasil.voice").line, found.moment, found.vars)
  if ok and line then
    return line
  end
  local took, take = pcall(take_for, region, found)
  return took and take or nil
end

---@class YggDesktopMoment
---@field said? string the line she just said out loud, shown so the words match
---@field cwd? string the folder Claude works in
---@field session_id? string
---@field quiet? boolean an expedition keeps everything quiet

--- Calls you back for one of Claude's moments, unless it is not worth it, a terminal is already in
--- front or an expedition runs.
---@param found { moment: string, vars?: table<string, string> }|nil from summon's moments.outside
---@param info YggDesktopMoment
function M.moment(found, info)
  if not found or not actions.WORTH[found.moment] or info.quiet or not M.available() then
    return
  end
  if actions.watching(M.front_app()) then
    return
  end
  local region = require("yggdrasil.themes").current()
  local label = actions.WORTH[found.moment]
  local ok, image = pcall(require("yggdrasil.hud.photos").portrait_file, region)
  M.post({
    title = region.character or require("yggdrasil.franchise").name(),
    subtitle = actions.subtitle(found.moment, info.cwd),
    message = info.said or line_for(region, found) or label,
    group = actions.group(info.session_id),
    activate = actions.app_for(vim.env.TERM_PROGRAM),
    image = ok and image or nil,
  })
end

return M
