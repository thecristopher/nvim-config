-- macOS notifications in the week's voice when Claude finishes, fails or needs you while you look
-- at another app: her name, her line, her portrait, and a click brings the terminal back.
-- Runs inside Claude Code's hook (yggdrasil/claude_ui/hook), so it works with or without nvim open,
-- and from the terminal's own notification inside nvim when the hooks do not run.
local actions = require("yggdrasil.desktop.actions")

local M = {}

local PROBE_TIMEOUT_MS = 500
local DIAGNOSE_TIMEOUT_MS = 3000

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

--- Probes focus without blocking the editor's input loop.
---@param done fun(bundle:string?)
function M.probe(done)
  vim.system(
    { "lsappinfo", "front" },
    { text = true, timeout = PROBE_TIMEOUT_MS },
    vim.schedule_wrap(function(front)
      local target = vim.trim(front.stdout or "")
      if front.code ~= 0 or target == "" then
        return done(nil)
      end
      vim.system(
        { "lsappinfo", "info", "-only", "bundleid", target },
        { text = true, timeout = PROBE_TIMEOUT_MS },
        vim.schedule_wrap(function(result)
          done(result.code == 0 and actions.bundle_of(result.stdout) or nil)
        end)
      )
    end)
  )
end

--- Checks foreground visibility asynchronously, failing quietly when macOS cannot answer.
---@param done fun(away:boolean)
function M.check_away(done)
  if not M.available() then
    return done(false)
  end
  M.probe(function(bundle)
    done(bundle ~= nil and not actions.watching(bundle) and not switched_off())
  end)
end

--- What macOS allows terminal-notifier to show, asked without posting, nil when it did not answer.
---@return YggDesktopDiagnosis|nil
function M.diagnose()
  local ok, result = pcall(function()
    return vim
      .system({ "terminal-notifier", "-diagnose" }, { text = true })
      :wait(DIAGNOSE_TIMEOUT_MS)
  end)
  -- it may exit with an error when it finds a problem, the report on stdout still says which
  local diagnosis = ok and actions.diagnosis(result.stdout) or nil
  if not (diagnosis and diagnosis.authorization) then
    return nil
  end
  return diagnosis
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
---@field wait? boolean keep a transient hook process alive until the focus probe finishes

--- Opens a page in the browser without waiting for it.
---@param url string
function M.open(url)
  pcall(vim.ui.open, url)
end

--- Calls you back for one of Claude's moments, unless it is not worth it, a terminal is already in
--- front or an expedition runs. A PR Claude opened shows up in the browser instead, wherever you look.
---@param found { moment: string, vars?: table<string, string> }|nil from summon's moments.outside
---@param info YggDesktopMoment
function M.moment(found, info)
  if not found or not actions.WORTH[found.moment] or info.quiet or switched_off() then
    return
  end
  local page = actions.page_for(found)
  if page then
    return M.open(page)
  end
  local completed = false
  M.check_away(function(away)
    if away then
      M.post_moment(found, info)
    end
    completed = true
  end)
  if info.wait then
    vim.wait(2 * PROBE_TIMEOUT_MS + 100, function()
      return completed
    end, 10)
  end
end

--- Posts the note for a moment already judged worth it, in her words when she just said it.
---@param found { moment: string, vars?: table<string, string> }
---@param info YggDesktopMoment
function M.post_moment(found, info)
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

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_desktop", { clear = true })
  require("yggdrasil.desktop.terminal").setup(group)
end

return M
