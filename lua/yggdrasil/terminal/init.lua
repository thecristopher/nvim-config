-- Restyles the terminal around nvim with the franchise: the background follows the region,
-- iTerm can switch to a profile per franchise (fonts live there), Kitty takes its opacity, and
-- Ghostty reloads a config file written from the skin. :Opacity or <leader>uo overrides the
-- skin's opacity in Kitty and Ghostty until set back to skin.
-- vim.g.yggdrasil_terminal_background = false leaves the terminal alone.
local actions = require("yggdrasil.terminal.actions")
local ghostty = require("yggdrasil.terminal.actions.ghostty")

local M = {}

local detected

--- Names the terminal nvim runs in.
---@return string
function M.name()
  detected = detected or actions.detect(vim.env)
  return detected
end

-- Wait for the asynchronous reply before letting Snacks cache its image capabilities.
local images = { asked = false, known = false }

local function refresh_image_env()
  local terminal = Snacks.image.terminal
  terminal._env = nil
  local answer = terminal._terminal and terminal._terminal.terminal
  if not actions.direct_ghostty(vim.env, answer) or not terminal.envs then
    return
  end
  -- Use the plugin's own Ghostty profile so placement and transport agree.
  for _, profile in ipairs(terminal.envs()) do
    if profile.name == "ghostty" and not profile.env then
      profile.env = { TERM = "^xterm%-ghostty$" }
      return
    end
  end
end

local function images_answered()
  if images.known then
    return
  end
  images.known = true
  pcall(refresh_image_env)
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilImagesKnown", modeline = false })
end

local function ask_terminal_about_images()
  if images.asked then
    return
  end
  images.asked = true
  -- inside the pcall, so a config without snacks.nvim draws half blocks instead of failing
  local ok = pcall(function()
    Snacks.image.terminal.detect(vim.schedule_wrap(images_answered))
  end)
  if not ok then
    images.known = true
  end
end

--- Whether pixels should wait: the terminal has not answered yet and its name says it can draw them.
--- `User YggdrasilImagesKnown` fires once it answers.
---@return boolean
function M.awaiting_images()
  ask_terminal_about_images()
  return not images.known and actions.images(M.name())
end

--- Tells whether portraits can be drawn as real images instead of chafa's half blocks. Answers
--- false while the terminal has not replied, unless opts.wait asks to block for the answer.
---@param opts? { wait: boolean }
---@return boolean
function M.supports_images(opts)
  ask_terminal_about_images()
  if not images.known then
    if not (opts and opts.wait) then
      return false
    end
    pcall(function()
      Snacks.image.terminal.detect()
    end)
    images_answered()
  end
  local ok, supported = pcall(function()
    return Snacks.image.supports_terminal()
  end)
  if ok then
    return supported == true
  end
  return actions.images(M.name())
end

--- Tells whether this file can be drawn as real pixels, so anything else falls back to chafa
--- instead of leaving a blank space.
---@param file string image path
---@return boolean
function M.can_draw(file)
  if not M.supports_images() then
    return false
  end
  local has_magick = vim.fn.executable("magick") == 1 or vim.fn.executable("convert") == 1
  return actions.pixels_for(file, has_magick)
end

local function send(sequence)
  if #vim.api.nvim_list_uis() == 0 then
    return
  end
  pcall(vim.api.nvim_chan_send, vim.v.stderr, actions.passthrough(sequence, vim.env.TMUX ~= nil))
end

-- what the terminal already wears, so nothing is sent twice: a repeated iTerm profile reloads the
-- font and resizes the window, which made every region preview shake the whole editor
local worn = {}

local function skin()
  return require("yggdrasil.franchise").current().skin.terminal or {}
end

local function paint_background()
  if vim.g.yggdrasil_terminal_background == false then
    return
  end
  local base = require("yggdrasil.themes").palette().base
  if worn.background == base then
    return
  end
  worn.background = base
  send(actions.background(base))
end

-- iTerm only switches to profiles that exist, so this waits for an explicit opt in
local function apply_profile()
  if M.name() ~= "iterm" or not vim.g.yggdrasil_iterm_profiles then
    return
  end
  local profile = skin().iterm_profile
  if not profile or worn.profile == profile then
    return
  end
  worn.profile = profile
  send(actions.iterm_profile(profile))
end

-- the opacity picked with :Opacity, kept across restarts and franchise switches
local OPACITY_FILE = vim.fn.stdpath("state") .. "/yggdrasil_opacity"

local chosen_opacity

-- read again before every use, since any other nvim may have chosen another one since
local function load_opacity()
  chosen_opacity = nil
  if vim.uv.fs_stat(OPACITY_FILE) then
    local ok, lines = pcall(vim.fn.readfile, OPACITY_FILE, "", 1)
    chosen_opacity = ok and lines[1] and actions.parse_opacity(lines[1]) or nil
  end
end

local function apply_opacity()
  load_opacity()
  local opacity = chosen_opacity or skin().kitty_opacity
  if M.name() ~= "kitty" or not vim.g.yggdrasil_kitty_remote or not opacity then
    return
  end
  if worn.opacity == opacity then
    return
  end
  worn.opacity = opacity
  vim.system({ "kitty", "@", "set-background-opacity", tostring(opacity) })
end

-- Ghostty includes this file from its own config with `config-file = ?~/.config/ghostty/yggdrasil`
local PLATFORM = require("yggdrasil.platform").name()
local GHOSTTY_FILE = ghostty.file(PLATFORM, vim.env)

local function wants_ghostty()
  return M.name() == "ghostty"
    and vim.g.yggdrasil_ghostty_config
    and ghostty.dressable(PLATFORM, vim.env.TERM_PROGRAM_VERSION)
end

-- every nvim dressing Ghostty leaves its pid here, so only the last one to leave undresses it
local INSTANCES_DIR = vim.fn.stdpath("state") .. "/yggdrasil_ghostty"

local function own_pid()
  return vim.fn.getpid()
end

local function register_instance()
  vim.fn.mkdir(INSTANCES_DIR, "p")
  require("yggdrasil.utils").write_state(INSTANCES_DIR .. "/" .. own_pid(), {})
end

local function is_alive(pid)
  local ok, result = pcall(vim.uv.kill, pid, 0)
  return ok and result == 0
end

-- forgets this nvim and any that died without saying goodbye, then lists who is still around
local function unregister_instance()
  pcall(vim.fn.delete, INSTANCES_DIR .. "/" .. own_pid())
  local names = require("yggdrasil.utils").list_dir(INSTANCES_DIR)
  local alive = actions.others_alive(names, own_pid(), is_alive)
  for _, name in ipairs(names) do
    if not vim.tbl_contains(alive, tonumber(name)) then
      pcall(vim.fn.delete, INSTANCES_DIR .. "/" .. name)
    end
  end
  return alive
end

-- Ghostty applies the new config a moment after AppleScript returns, so the settle waits a little more
local SETTLE_MS = 300

-- a reload drops the images of every tab, so the nvim that reloads leaves a note here and every
-- other nvim watching it draws its images again
local SETTLED_FILE = vim.fn.stdpath("state") .. "/yggdrasil_ghostty_settled"
local SETTLED_POLL_MS = 1000

local function fire_settled()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTerminalSettled", modeline = false })
end

-- tells everyone the terminal finished reloading, images drawn before it may need drawing again
local function settled()
  vim.defer_fn(function()
    require("yggdrasil.utils").write_state(
      SETTLED_FILE,
      { actions.settle_note(own_pid(), vim.uv.hrtime()) }
    )
    fire_settled()
  end, SETTLE_MS)
end

local settled_watch = nil

local function on_settled_note(err)
  if err then
    return
  end
  local ok, lines = pcall(vim.fn.readfile, SETTLED_FILE, "", 1)
  if ok and actions.settled_by_other(lines[1], own_pid()) then
    fire_settled()
  end
end

-- polled instead of fs_event, which loses the file when it is replaced on write
local function watch_settled()
  if settled_watch then
    return
  end
  settled_watch = assert(vim.uv.new_fs_poll())
  settled_watch:start(SETTLED_FILE, SETTLED_POLL_MS, vim.schedule_wrap(on_settled_note))
end

-- Ghostty on Linux takes no AppleScript, its own process reloads on a signal
local LISTING = { "ps", "-eo", "pid=,ppid=,comm=" }

local function signal_ghostty(result)
  local owner = result.code == 0 and ghostty.owner(result.stdout or "", own_pid())
  if owner then
    vim.uv.kill(owner, "sigusr2")
  end
end

---@param leaving? boolean nvim closes right after, so the signal has to be out before
local function reload_by_signal(leaving)
  if leaving then
    return signal_ghostty(vim.system(LISTING, { text = true }):wait(500))
  end
  vim.system(
    LISTING,
    { text = true },
    vim.schedule_wrap(function(result)
      signal_ghostty(result)
      settled()
    end)
  )
end

-- writes and reloads only when the file changes, every reload makes Ghostty lay out its fonts again.
-- It is compared with the file and not with what this nvim last wrote, which another one may have
-- replaced
---@param settings GhosttySettings|nil
---@param leaving? boolean the reload outlives this nvim, and nobody here waits for it
local function write_ghostty(settings, leaving)
  local lines = actions.ghostty_config(settings)
  local ok, current = pcall(vim.fn.readfile, GHOSTTY_FILE)
  if ok and vim.deep_equal(current, lines) then
    return
  end
  vim.fn.mkdir(vim.fs.dirname(GHOSTTY_FILE), "p")
  -- written aside and renamed over, so Ghostty (or another nvim) never reads half a file
  local staged = ("%s.%d.tmp"):format(GHOSTTY_FILE, own_pid())
  vim.fn.writefile(lines, staged)
  vim.uv.fs_rename(staged, GHOSTTY_FILE)
  if PLATFORM ~= "mac" then
    return reload_by_signal(leaving)
  end
  local reload = { "osascript", "-e", actions.ghostty_reload_script() }
  if leaving then
    -- let go of the process, or nvim would wait for it before it closes
    local process = vim.uv.spawn(reload[1], { args = vim.list_slice(reload, 2), detached = true })
    if process then
      process:unref()
    end
    return
  end
  vim.system(reload, {}, vim.schedule_wrap(settled))
end

-- the shaders move on their own, so they follow motion's switch and an expedition stills them too
local function wants_shaders()
  return vim.g.yggdrasil_shaders ~= false and vim.g.yggdrasil_motion ~= false
end

--- Tells whether Ghostty draws the cursor trail with a shader, so smear-cursor steps aside.
---@return boolean
function M.draws_cursor_trail()
  return wants_ghostty() == true and wants_shaders() and #(skin().shaders or {}) > 0
end

local apply_ghostty

-- whether the terminal window is in front, which decides who writes the file every nvim shares, and a
-- desktop notification is only worth it when it is not
local focused = true
-- what changed here while another tab or app was in front, applied on the way back
local waiting = false

-- the backdrop renders in the background the first time, and dresses Ghostty once it is on disk
local function backdrop_path()
  return require("yggdrasil.backdrop").path(function()
    vim.schedule(apply_ghostty)
  end)
end

local fonts_found = {}

-- Linux keeps each family in a folder of its own, macOS puts every font in one
local function has_font(folder, prefix)
  local function matches(name)
    return vim.startswith(name, prefix)
  end
  if PLATFORM == "mac" then
    return vim.iter(require("yggdrasil.utils").list_dir(folder)):any(matches)
  end
  return vim.fs.find(matches, { path = folder, type = "file", limit = 1 })[1] ~= nil
end

local function font_installed(family)
  if fonts_found[family] == nil then
    local prefix = actions.font_file_prefix(family)
    local folders = require("yggdrasil.sigils.actions").font_folders(PLATFORM, vim.env)
    fonts_found[family] = vim.iter(folders):any(function(folder)
      return has_font(folder, prefix)
    end)
  end
  return fonts_found[family]
end

-- the sigils' range drawn from their own font, only once the font is installed
local function sigils_map()
  local sigils = require("yggdrasil.sigils")
  if not sigils.installed() then
    return nil
  end
  return require("yggdrasil.sigils.actions").codepoint_map()
end

-- nil while the backdrop still renders: a config without it would reload Ghostty twice
local function ghostty_settings()
  local backdrop, rendering = backdrop_path()
  if rendering then
    return nil
  end
  local settings =
    actions.with_opacity(ghostty.settings_for(skin().ghostty, PLATFORM), chosen_opacity)
  settings = actions.with_cell_opacity(settings)
  settings = actions.with_fonts(settings, skin().fonts, font_installed)
  settings = actions.with_codepoint_map(settings, sigils_map())
  settings = actions.with_backdrop(settings, backdrop)
  if not wants_shaders() then
    return settings
  end
  local folder = vim.fs.joinpath(require("yggdrasil.utils").root(), "shaders")
  return actions.with_shaders(settings, skin().shaders, folder)
end

function apply_ghostty()
  if not wants_ghostty() then
    return
  end
  if not focused then
    waiting = true
    return
  end
  waiting = false
  load_opacity()
  local settings = ghostty_settings()
  if not settings then
    return
  end
  if not worn.ghostty then
    worn.ghostty = true
    register_instance()
    watch_settled()
  end
  write_ghostty(settings)
  local image = settings["background-image"] --[[@as string?]]
  require("yggdrasil.backdrop").prune({ image })
end

--- Dresses the terminal for the franchise in use.
function M.apply()
  paint_background()
  apply_profile()
  apply_opacity()
  apply_ghostty()
end

--- Tells whether this terminal can take an opacity from nvim.
---@return boolean
function M.takes_opacity()
  if M.name() == "kitty" then
    return vim.g.yggdrasil_kitty_remote == true
  end
  return wants_ghostty() == true
end

-- only Kitty needs a clear body to show its opacity: Ghostty applies it to every cell
-- (with_cell_opacity), so its body stays opaque and every blended float, banner and fog mixes
-- with the page instead of with black. The backdrop then shows through that opacity alone
local function see_through()
  return chosen_opacity ~= nil and chosen_opacity < 1 and not wants_ghostty()
end

-- the terminal's own background already wears the region base, so the body looks the same,
-- only now the terminal's opacity reaches it
local function clear_body_backgrounds()
  if not see_through() then
    return
  end
  for _, name in ipairs(actions.body_groups(vim.api.nvim_get_hl(0, {}))) do
    local attrs = vim.api.nvim_get_hl(0, { name = name }) --[[@as vim.api.keyset.highlight]]
    attrs.bg = nil
    vim.api.nvim_set_hl(0, name, attrs)
  end
end

--- Sets the terminal's opacity and remembers it, nil goes back to the franchise skin's.
---@param opacity number|nil between 0.1 and 1
function M.set_opacity(opacity)
  local was_see_through = see_through()
  chosen_opacity = opacity
  if opacity then
    require("yggdrasil.utils").write_state(OPACITY_FILE, { tostring(opacity) })
  else
    pcall(vim.fn.delete, OPACITY_FILE)
  end
  apply_opacity()
  apply_ghostty()
  if was_see_through and not see_through() and vim.g.colors_name then
    -- reloading paints the body backgrounds back
    vim.cmd.colorscheme(vim.g.colors_name)
    return
  end
  clear_body_backgrounds()
end

--- Opens a picker with the opacity steps plus going back to the skin's.
function M.pick_opacity()
  if not M.takes_opacity() then
    vim.notify(
      "Opacity needs Kitty with yggdrasil_kitty_remote or Ghostty with yggdrasil_ghostty_config",
      vim.log.levels.WARN,
      { title = "Terminal" }
    )
    return
  end
  local choices = vim.list_extend({ "skin" }, actions.OPACITY_STEPS)
  vim.ui.select(choices, {
    prompt = "Terminal opacity",
    format_item = function(choice)
      if choice == "skin" then
        return "Follow the franchise skin"
      end
      local mark = choice == chosen_opacity and "  (current)" or ""
      return actions.opacity_label(choice) .. mark
    end,
  }, function(choice)
    if choice == nil then
      return
    end
    M.set_opacity(choice ~= "skin" and tonumber(choice) or nil)
  end)
end

local function opacity_command(cmd)
  if cmd.args == "" then
    return M.pick_opacity()
  end
  if cmd.args == "skin" then
    return M.set_opacity(nil)
  end
  local opacity = actions.parse_opacity(cmd.args)
  if not opacity then
    vim.notify("Opacity takes 0.9, 90, 90% or skin", vim.log.levels.ERROR, { title = "Terminal" })
    return
  end
  M.set_opacity(opacity)
end

--- Tells whether the terminal around nvim has the focus.
---@return boolean
function M.focused()
  return focused
end

--- Sets the terminal's own progress bar (Ghostty draws it on the window, even from another tab).
---@param state "clear"|"value"|"error"|"busy"|"paused"
---@param fraction number|nil 0 to 1
function M.progress(state, fraction)
  if actions.NATIVE_PROGRESS[M.name()] then
    send(actions.progress_bar(state, fraction))
  end
end

--- Posts a desktop notification through the terminal, where the terminal can.
---@param title string
---@param body string
function M.notify_desktop(title, body)
  if actions.DESKTOP_NOTIFICATIONS[M.name()] then
    send(actions.desktop_notification(title, body))
  end
end

local function restore()
  M.progress("clear")
  send(actions.reset_background())
  if M.name() == "iterm" and vim.g.yggdrasil_iterm_profiles then
    send(actions.iterm_profile(vim.g.yggdrasil_iterm_default_profile or "Default"))
  end
  -- other nvims still wear the skin, so only the last one to leave hands Ghostty its own look back
  if wants_ghostty() and worn.ghostty and #unregister_instance() == 0 then
    write_ghostty(nil, true)
  end
  -- the terminal is back to its own look, so the next apply has to send everything again
  worn = {}
end

-- a suspended nvim hands the shell its own background back but leaves Ghostty's file alone:
-- reloading it twice (now and on resume) would lay out the fonts again and drop every image
local function suspend()
  send(actions.reset_background())
  worn.background = nil
end

function M.setup()
  load_opacity()
  vim.api.nvim_create_user_command("Opacity", opacity_command, {
    nargs = "?",
    complete = function()
      local steps = vim.tbl_map(function(opacity)
        return tostring(math.floor(opacity * 100 + 0.5))
      end, actions.OPACITY_STEPS)
      return vim.list_extend({ "skin" }, steps)
    end,
    desc = "Set the terminal opacity",
  })
  local group = vim.api.nvim_create_augroup("yggdrasil_terminal", { clear = true })
  -- regions only recolor, the profile and its font belong to the franchise
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = paint_background })
  -- runs before the region crossfade reads the new colors, so the fade keeps the body clear
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = clear_body_backgrounds })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilRegionSettled",
    callback = function()
      paint_background()
      -- a preview passes in a moment, and every Ghostty reload makes it lay out its fonts again
      if not require("yggdrasil.themes").previewing then
        apply_ghostty()
      end
    end,
  })
  vim.api.nvim_create_autocmd(
    "User",
    { group = group, pattern = "YggdrasilFranchise", callback = M.apply }
  )
  vim.api.nvim_create_autocmd(
    "User",
    { group = group, pattern = "YggdrasilMotion", callback = apply_ghostty }
  )
  vim.api.nvim_create_autocmd({ "UIEnter", "VimResume" }, { group = group, callback = M.apply })
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      focused = true
      if waiting then
        apply_ghostty()
      end
    end,
  })
  vim.api.nvim_create_autocmd("FocusLost", {
    group = group,
    callback = function()
      focused = false
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = restore })
  vim.api.nvim_create_autocmd("VimSuspend", { group = group, callback = suspend })
end

return M
