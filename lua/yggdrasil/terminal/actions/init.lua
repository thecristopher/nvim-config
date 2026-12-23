-- What the terminal around nvim is and the escape sequences that restyle it. Pure logic only.
local M = {}

---@alias GhosttySettings table<string, string|number|boolean|string[]>

-- terminals that speak the kitty graphics protocol, so snacks can draw real images
M.IMAGE_TERMINALS = { kitty = true, ghostty = true, wezterm = true }

--- Names the terminal from its environment variables.
---@param env table<string, string?> like vim.env
---@return string name one of kitty, ghostty, wezterm, iterm or unknown
function M.detect(env)
  if env.KITTY_WINDOW_ID or env.TERM == "xterm-kitty" then
    return "kitty"
  end
  if env.GHOSTTY_RESOURCES_DIR or env.TERM_PROGRAM == "ghostty" then
    return "ghostty"
  end
  if env.TERM_PROGRAM == "WezTerm" then
    return "wezterm"
  end
  if env.TERM_PROGRAM == "iTerm.app" then
    return "iterm"
  end
  return "unknown"
end

--- Recover a missed terminal reply only in a direct local Ghostty session.
---@param env table<string, string?>
---@param answer? string terminal reported by Snacks
---@return boolean
function M.direct_ghostty(env, answer)
  if answer and answer ~= "unknown" and answer ~= "" then
    return false
  end
  for _, key in ipairs({
    "TMUX",
    "STY",
    "ZELLIJ",
    "SSH_CONNECTION",
    "SSH_CLIENT",
    "SSH_TTY",
    "SNACKS_GHOSTTY",
  }) do
    if env[key] then
      return false
    end
  end
  return env.TERM == "xterm-ghostty" and env.TERM_PROGRAM == "ghostty"
end

--- Tells whether a terminal can show the portraits as real images.
---@param name string from M.detect
---@return boolean
function M.images(name)
  return M.IMAGE_TERMINALS[name] == true
end

--- Tells whether snacks can draw a file as pixels: PNG as it is, anything else only through ImageMagick.
---@param file string image path
---@param has_magick boolean whether magick or convert is installed
---@return boolean
function M.pixels_for(file, has_magick)
  return has_magick or file:lower():match("%.png$") ~= nil
end

--- Sequence that paints the terminal's own background, the margin around nvim included.
---@param hex string like "#0E0908"
---@return string
function M.background(hex)
  return "\27]11;" .. hex .. "\7"
end

--- Sequence that gives the terminal its own background back.
---@return string
function M.reset_background()
  return "\27]111\7"
end

--- Sequence that switches iTerm to a profile, which is how iTerm changes font and transparency.
---@param profile string profile name as it appears in iTerm's settings
---@return string
function M.iterm_profile(profile)
  return "\27]1337;SetProfile=" .. profile .. "\7"
end

--- Lines of the Ghostty config the franchise wears, keys sorted so the file only changes with the skin.
--- A list value repeats its key in order, which is how Ghostty stacks shaders.
---@param settings GhosttySettings|nil Ghostty config keys and values
---@return string[]
function M.ghostty_config(settings)
  local lines = { "# written by Yggdrasil from the franchise skin, edits here are overwritten" }
  local source = settings or {}
  local keys = vim.tbl_keys(source)
  table.sort(keys)
  for _, key in ipairs(keys) do
    local values = source[key]
    if type(values) ~= "table" then
      values = { values }
    end
    for _, value in ipairs(values) do
      lines[#lines + 1] = key .. " = " .. tostring(value)
    end
  end
  return lines
end

--- Ghostty settings with the franchise's shaders stacked in order, leaving the skin's table untouched.
---@param settings GhosttySettings|nil the skin's Ghostty keys
---@param names string[]|nil shaders under the shaders folder without extension, like "elizabeth/cursor_hearts"
---@param folder string absolute path of the shaders folder
---@return GhosttySettings|nil
function M.with_shaders(settings, names, folder)
  if not names or #names == 0 then
    return settings
  end
  local merged = vim.deepcopy(settings or {})
  merged["custom-shader"] = vim.tbl_map(function(name)
    return vim.fs.joinpath(folder, name .. ".glsl")
  end, names)
  -- only while Ghostty is focused, an unfocused window does not burn the GPU on a cursor trail
  merged["custom-shader-animation"] = true
  return merged
end

-- steps the opacity picker offers, from solid to the most see through that stays readable
M.OPACITY_STEPS = { 1, 0.97, 0.94, 0.9, 0.85, 0.8, 0.75, 0.7 }

--- Reads an opacity typed as 0.9, 90 or 90%.
---@param text string
---@return number|nil opacity between 0.1 and 1, nil when it is not one
function M.parse_opacity(text)
  local digits, percent = vim.trim(text or ""):match("^([%d%.]+)(%%?)$")
  local value = tonumber(digits)
  if not value then
    return nil
  end
  if percent == "%" or value > 1 then
    value = value / 100
  end
  if value < 0.1 or value > 1 then
    return nil
  end
  return value
end

--- Shows an opacity as a percentage.
---@param opacity number between 0 and 1
---@return string like "94%"
function M.opacity_label(opacity)
  return string.format("%d%%", math.floor(opacity * 100 + 0.5))
end

--- Ghostty settings with the chosen opacity laid over the skin's, leaving the skin's table untouched.
---@param settings GhosttySettings|nil the skin's Ghostty keys
---@param opacity number|nil chosen opacity, nil keeps the skin's
---@return GhosttySettings|nil
function M.with_opacity(settings, opacity)
  if not opacity then
    return settings
  end
  local merged = vim.deepcopy(settings or {})
  merged["background-opacity"] = opacity
  return merged
end

--- Ghostty settings whose translucency also reaches cells with their own background. Ghostty
--- keeps those opaque by default, so every float (on mantle) would read darker than the body,
--- which lets the desktop through. Opaque settings stay as they are.
---@param settings GhosttySettings|nil
---@return GhosttySettings|nil
function M.with_cell_opacity(settings)
  local opacity = settings and settings["background-opacity"]
  if not settings or type(opacity) ~= "number" or opacity >= 1 then
    return settings
  end
  local merged = vim.deepcopy(settings)
  merged["background-opacity-cells"] = true
  return merged
end

--- Ghostty settings with a backdrop image behind the cells, leaving the skin's table untouched.
---@param settings GhosttySettings|nil the skin's Ghostty keys
---@param path string|nil the image, nil keeps the settings as they are
---@return GhosttySettings|nil
function M.with_backdrop(settings, path)
  if not path then
    return settings
  end
  local merged = vim.deepcopy(settings or {})
  merged["background-image"] = path
  merged["background-image-fit"] = "cover"
  merged["background-image-position"] = "center"
  return merged
end

--- The file name prefix a font family installs under, the way Nerd Fonts name their files.
---@param family string like "MonaspiceKr Nerd Font Mono"
---@return string like "MonaspiceKrNerdFontMono"
function M.font_file_prefix(family)
  return (family:gsub("%s+", ""))
end

--- Ghostty settings wearing the franchise's fonts, each one only when it is installed, so a
--- machine without them keeps the skin's font instead of Ghostty's fallback.
---@param settings GhosttySettings|nil the skin's Ghostty keys
---@param fonts { family?: string, italic?: string, features?: string[] }|nil the skin's fonts
---@param installed fun(family: string): boolean
---@return GhosttySettings|nil
function M.with_fonts(settings, fonts, installed)
  if not fonts then
    return settings
  end
  local merged = vim.deepcopy(settings or {})
  if fonts.family and installed(fonts.family) then
    merged["font-family"] = fonts.family
    merged["font-feature"] = fonts.features
  end
  if fonts.italic and installed(fonts.italic) then
    merged["font-family-italic"] = fonts.italic
    merged["font-family-bold-italic"] = fonts.italic
  end
  return merged
end

--- Ghostty settings that draw a codepoint range from a font of its own, leaving the skin untouched.
---@param settings GhosttySettings|nil the skin's Ghostty keys
---@param map string|nil like "U+10E000-U+10E0FF=Yggdrasil Sigils", nil keeps the settings
---@return GhosttySettings|nil
function M.with_codepoint_map(settings, map)
  if not map then
    return settings
  end
  local merged = vim.deepcopy(settings or {})
  merged["font-codepoint-map"] = map
  return merged
end

--- Names the groups that paint the editor body, so clearing their background lets a see through
--- terminal show behind the text. Floats and side panels keep their own shade and stay solid.
---@param highlights table<string, vim.api.keyset.get_hl_info> like nvim_get_hl(0, {})
---@return string[] names sorted
function M.body_groups(highlights)
  local body = highlights.Normal and highlights.Normal.bg
  local names = {}
  for name, attrs in pairs(highlights) do
    local is_body = name == "Normal" or name == "NormalNC" or (body ~= nil and attrs.bg == body)
    if is_body and attrs.bg and not attrs.link then
      names[#names + 1] = name
    end
  end
  table.sort(names)
  return names
end

--- Lists the other nvims still dressing the terminal, from the pid files they left.
---@param names string[] file names in the instances folder, each one a pid
---@param own integer this nvim's pid
---@param is_alive fun(pid: integer): boolean
---@return integer[] pids
function M.others_alive(names, own, is_alive)
  local alive = {}
  for _, name in ipairs(names) do
    local pid = tonumber(name)
    if pid and pid ~= own and is_alive(pid) then
      alive[#alive + 1] = pid
    end
  end
  return alive
end

--- The note an nvim leaves once Ghostty reloads, so the others know to send their images again.
---@param pid integer the nvim that reloaded
---@param stamp number anything that changes on every reload
---@return string
function M.settle_note(pid, stamp)
  return ("%d %d"):format(pid, stamp)
end

--- Tells whether a settle note was left by another nvim, the one that reloaded already redrew.
---@param note string|nil first line of the note
---@param own integer this nvim's pid
---@return boolean
function M.settled_by_other(note, own)
  local pid = tonumber((note or ""):match("^(%d+)"))
  return pid ~= nil and pid ~= own
end

--- AppleScript that makes Ghostty read its config again. Any terminal works as the target,
--- reload_config applies to the whole app.
---@return string
function M.ghostty_reload_script()
  return 'tell application "Ghostty" to perform action "reload_config" on terminal 1'
end

-- terminals that draw a progress bar from OSC 9;4 and post desktop notifications from OSC 777
M.NATIVE_PROGRESS = { ghostty = true }
M.DESKTOP_NOTIFICATIONS = { ghostty = true }

-- the ConEmu progress states, as OSC 9;4 numbers them
M.PROGRESS_STATES = { clear = 0, value = 1, error = 2, busy = 3, paused = 4 }

--- Sequence that sets the terminal's own progress bar.
---@param state "clear"|"value"|"error"|"busy"|"paused"
---@param fraction number|nil 0 to 1, ignored while busy or clear
---@return string
function M.progress_bar(state, fraction)
  local percent = math.floor(math.max(0, math.min(1, fraction or 0)) * 100 + 0.5)
  return ("\27]9;4;%d;%d\7"):format(M.PROGRESS_STATES[state], percent)
end

-- OSC 777 splits its fields on semicolons and ends on a control character, so both go
local function notification_field(text)
  return vim.trim((text or ""):gsub("[%c;]+", " "))
end

--- Sequence that posts a desktop notification through the terminal.
---@param title string
---@param body string
---@return string
function M.desktop_notification(title, body)
  return ("\27]777;notify;%s;%s\7"):format(notification_field(title), notification_field(body))
end

--- Wraps a sequence so it passes through tmux to the real terminal.
---@param sequence string
---@param inside_tmux boolean
---@return string
function M.passthrough(sequence, inside_tmux)
  if not inside_tmux then
    return sequence
  end
  return "\27Ptmux;" .. sequence:gsub("\27", "\27\27") .. "\27\\"
end

return M
