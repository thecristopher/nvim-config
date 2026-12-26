-- :checkhealth yggdrasil: the programs Yggdrasil calls, every franchise's lore, plus what the
-- terminal can do for them.
local M = {}

local function portrait_exists(file)
  return vim.fn.filereadable(require("yggdrasil.utils").root() .. "/images/portraits/" .. file) == 1
end

local function check_franchises()
  local actions = require("yggdrasil.franchise.actions")
  local validate = require("yggdrasil.franchise.actions.validate")
  actions.rediscover()
  for _, name in ipairs(actions.all_names()) do
    vim.health.start("Franchise: " .. name)
    local ok, lore = pcall(actions.lore, name)
    if not ok then
      vim.health.error("lore does not load: " .. tostring(lore))
    else
      local problems = validate.problems(lore, portrait_exists)
      if #problems == 0 then
        vim.health.ok(
          ("%s is ready, %d regions"):format(
            lore.title,
            #require("yggdrasil.franchise.universe").open_regions(lore)
          )
        )
      end
      for _, problem in ipairs(problems) do
        vim.health.warn(problem)
      end
    end
  end
end

local function check_terminal()
  vim.health.start("Terminal")
  local terminal = require("yggdrasil.terminal")
  vim.health.info("running in " .. terminal.name())
  local has_magick = vim.fn.executable("magick") == 1 or vim.fn.executable("convert") == 1
  if terminal.supports_images({ wait = true }) and has_magick then
    vim.health.ok("portraits render as real images")
  elseif terminal.supports_images() and vim.fn.executable("chafa") == 1 then
    vim.health.warn(
      "portraits render with chafa, install ImageMagick (`brew install imagemagick`) to show them as real images"
    )
  elseif vim.fn.executable("chafa") == 1 then
    vim.health.ok("portraits render with chafa, Kitty or Ghostty would show them as real images")
  else
    vim.health.warn("chafa is not installed, the hub shows no portraits")
  end
  if vim.fn.executable("afplay") == 1 or vim.fn.executable("paplay") == 1 then
    vim.health.ok("sounds can play, drop files into sounds/<franchise>/")
  else
    vim.health.info("no audio player found, sounds stay quiet")
  end
end

local function check_tools()
  vim.health.start("Tools")
  local tools = require("yggdrasil.tools")
  local executable = function(bin)
    return vim.fn.executable(bin) == 1
  end
  local platform = require("yggdrasil.platform")
  -- a Mac without Homebrew is still pointed at it
  local has_brew = platform.name() == "mac" or platform.has("brew")
  for _, tool in ipairs(tools.for_platform(tools.TOOLS, vim.fn.has("mac") == 1)) do
    local name = tools.name(tool)
    if tools.present(tool, executable) then
      vim.health.ok(("%s: %s"):format(name, tool.gives))
    else
      local report = tool.required and vim.health.error or vim.health.warn
      report(
        ("%s is missing, so no %s"):format(name, tool.gives),
        tools.how_to_install(tool, has_brew)
      )
    end
  end
end

local function check_wsl_clipboard()
  local clipboard = require("yggdrasil.clipboard")
  if clipboard.set_by_hand() then
    return vim.health.info("clipboard: g:clipboard is set by hand, Yggdrasil leaves it alone")
  end
  local tool = clipboard.tool()
  if tool ~= "osc52" then
    return vim.health.ok("clipboard: " .. tool)
  end
  vim.health.warn(
    "clipboard: OSC 52, a yank reaches Windows through the terminal but p only pastes what nvim copied",
    "install win32yank.exe on the Windows PATH, or wl-clipboard or xclip with WSLg"
  )
end

local function check_file_watching(platform)
  if platform.watches_files(platform.name(), platform.has) then
    return vim.health.ok("language servers hear about files changed outside nvim")
  end
  vim.health.info(
    "language servers do not hear about files changed outside nvim, inotifywait (inotify-tools) turns it on"
  )
end

-- names where the token is looked for, never reads it: asking could open an unlock prompt
local function check_jira_token(platform)
  local cfg = require("yggdrasil.jira").connection()
  if not cfg then
    return
  end
  local credentials = require("yggdrasil.jira.actions.credentials")
  local sources = credentials.sources(platform.name(), cfg, platform.has)
  if #sources == 0 then
    return vim.health.warn(credentials.missing(platform.name(), sources))
  end
  for _, source in ipairs(sources) do
    vim.health.info("Jira looks for its token in " .. source.name)
  end
end

local function check_platform()
  vim.health.start("Platform")
  local platform = require("yggdrasil.platform")
  vim.health.info("running on " .. platform.name())
  if platform.name() == "wsl" then
    check_wsl_clipboard()
  end
  check_file_watching(platform)
  check_jira_token(platform)
end

-- macOS can turn terminal-notifier off, and then every note fails without a word
local function check_desktop()
  vim.health.start("Desktop notifications")
  local desktop = require("yggdrasil.desktop")
  if vim.fn.has("mac") == 0 or vim.fn.executable("terminal-notifier") == 0 then
    return vim.health.info("only on macOS with terminal-notifier, Tools says how to install it")
  end
  if not desktop.available() then
    return vim.health.info("the desktop switch is off, :Yggdrasil turns it on")
  end
  local diagnosis = desktop.diagnose()
  if not diagnosis then
    return vim.health.warn("terminal-notifier -diagnose did not answer, run it to see why")
  end
  local level, message, advice = require("yggdrasil.desktop.actions").verdict(diagnosis)
  vim.health[level](message, advice)
end

-- reports one visual layer: ok when it shows, info with the reason when it does not
local function layer(name, shows, why_not)
  if shows then
    vim.health.ok(name .. " shows")
  else
    vim.health.info(("%s is off: %s"):format(name, why_not))
  end
end

local function switch_off(name)
  return vim.g["yggdrasil_" .. name] == false
end

local function check_effects()
  vim.health.start("Visual layers")
  local terminal = require("yggdrasil.terminal").name()
  local ghostty = terminal == "ghostty"
  local motion = require("yggdrasil.motion").enabled()
  layer("animations", motion, "the motion switch is off or there is no UI")
  layer(
    "cursor trail shaders",
    ghostty and motion and not switch_off("shaders"),
    ghostty and "the shaders or motion switch is off" or "only Ghostty runs them"
  )
  layer(
    "sigils font",
    require("yggdrasil.sigils").drawable(),
    ghostty and "the sigils switch is off or fonts/YggdrasilSigils.otf is not installed"
      or "only Ghostty draws them"
  )
  layer(
    "backdrop",
    ghostty and require("yggdrasil.backdrop").wanted(),
    ghostty and "the backdrop switch is off or rsvg-convert is missing" or "only Ghostty hangs it"
  )
  layer("Neovide particles", vim.g.neovide ~= nil, "not running inside Neovide")
  local saved = require("yggdrasil.settings").state()
  if saved.profile then
    vim.health.info(
      ("profile %s is worn, :Yggdrasil profile off takes it off"):format(saved.profile)
    )
  end
end

function M.check()
  check_tools()
  check_platform()
  check_franchises()
  check_terminal()
  check_desktop()
  check_effects()
end

return M
