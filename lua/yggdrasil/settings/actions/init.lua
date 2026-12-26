-- Every on and off switch Yggdrasil reads from vim.g, the profiles that flip several at once, and
-- the rows the settings panel draws. Pure logic only.
local M = {}

---@class SettingsSwitch
---@field name string vim.g.yggdrasil_<name>
---@field desc string
---@field group string
---@field restart? boolean read once at startup, so a flip waits for the next one
---@field opt_in? boolean off until something turns it on, every other switch is on until set to false
---@field seeded? boolean yggdrasil/options.lua turns it on for this config, so a saved choice wins over it

-- the panel draws the groups in this order
M.GROUPS = { "Motion and effects", "Sound and voice", "Terminal", "Work" }

---@type SettingsSwitch[]
M.SWITCHES = {
  { name = "instinct", desc = "Automatic contextual hints", group = "Work" },
  { name = "quest", desc = "Quests move on when a PR opens or merges", group = "Work" },
  { name = "full_rate", desc = "Full animation rate", group = "Motion and effects" },
  { name = "motion", desc = "Every animation, <leader>um", group = "Motion and effects" },
  { name = "drift", desc = "Weather under the last line of prose", group = "Motion and effects" },
  {
    name = "cinema",
    desc = "Commit and PR scenes, letterbox, damage",
    group = "Motion and effects",
  },
  { name = "combat", desc = "Lock on, parry, rewind and coins", group = "Motion and effects" },
  { name = "pixels", desc = "The region's sprite on saves", group = "Motion and effects" },
  { name = "hearts", desc = "Glyphs flying off the approval heart", group = "Motion and effects" },
  { name = "banners", desc = "Banners on commits, PRs and trials", group = "Motion and effects" },
  { name = "fog", desc = "Fog, door or portal on travel", group = "Motion and effects" },
  { name = "title", desc = "The title screen once a day", group = "Motion and effects" },
  { name = "opening", desc = "The World Tree opens the day", group = "Motion and effects" },
  { name = "boss", desc = "Boss fights on branches and conflicts", group = "Motion and effects" },
  { name = "rest", desc = "Rest after idle minutes", group = "Motion and effects" },
  { name = "seasons", desc = "Halloween, winter and anniversaries", group = "Motion and effects" },
  { name = "zones", desc = "Banner on the first visit to a folder", group = "Motion and effects" },
  { name = "sound", desc = "Sound effects", group = "Sound and voice" },
  { name = "voice", desc = "Characters speak on moments", group = "Sound and voice" },
  {
    name = "director",
    desc = "Contextual companion memories and asides",
    group = "Sound and voice",
  },
  {
    name = "avatars",
    desc = "Companion expressions in dialogue, the HUD and the editor",
    group = "Sound and voice",
  },
  { name = "studio", desc = "Fresh voiced takes from the studio", group = "Sound and voice" },
  { name = "music", desc = "Now playing in the statusline", group = "Sound and voice" },
  { name = "music_duck", desc = "Lower the music while a voice speaks", group = "Sound and voice" },
  { name = "lyrics", desc = "Synced lyrics in the music panel", group = "Sound and voice" },
  {
    name = "lyrics_translation",
    desc = "Translate the sung line in the music panel",
    group = "Sound and voice",
  },
  { name = "shaders", desc = "Ghostty cursor trail shaders", group = "Terminal" },
  { name = "backdrop", desc = "The character's scene behind the text", group = "Terminal" },
  { name = "terminal_background", desc = "Paint the terminal's background", group = "Terminal" },
  {
    name = "sigils",
    desc = "Franchise sigils font in Ghostty",
    group = "Terminal",
    restart = true,
  },
  {
    name = "daylight",
    desc = "Dawn, golden hour and night tints",
    group = "Terminal",
  },
  {
    name = "ghostty_config",
    desc = "Ghostty wears the world's font and opacity",
    group = "Terminal",
    opt_in = true,
    seeded = true,
  },
  {
    name = "iterm_profiles",
    desc = "iTerm wears the world's profile",
    group = "Terminal",
    opt_in = true,
    seeded = true,
  },
  {
    name = "character_ui",
    desc = "Popups shaped by the week's character",
    group = "Terminal",
    restart = true,
  },
  { name = "ci", desc = "CI run in the statusline", group = "Work" },
  { name = "threads", desc = "PR review threads as virtual text", group = "Work" },
  { name = "reviews", desc = "PRs waiting on your review", group = "Work" },
  { name = "queue", desc = "The day's ranked queue on the HUD", group = "Work" },
  { name = "desk_daily", desc = "Sync the desk on the first nvim of the day", group = "Work" },
  { name = "logins", desc = "Run the day's logins when nvim opens", group = "Work" },
  { name = "desktop", desc = "Desktop notifications for Claude's work", group = "Work" },
  { name = "summon", desc = "Claude's panel follows what Claude does", group = "Work" },
  { name = "format", desc = "Format files when they are saved", group = "Work" },
  { name = "project_sessions", desc = "A session per project and branch", group = "Work" },
  { name = "autoroot", desc = "Change to the project root", group = "Work" },
  {
    name = "diagnostic_details",
    desc = "The line's diagnostic, whole, as you rest",
    group = "Work",
  },
  { name = "prompt_editor", desc = "Claude and Codex prompts open in this editor", group = "Work" },
  {
    name = "tree_watch",
    desc = "The explorer watches the disk all the time",
    group = "Work",
    restart = true,
    opt_in = true,
  },
  {
    name = "claude_ui",
    desc = "Dress Claude Code in the franchise",
    group = "Work",
    restart = true,
  },
}

-- each profile names only the switches it changes, the rest stay as they are
M.PROFILES = {
  cinematic = {
    desc = "Full effects and native animation timing",
    switches = {
      motion = true,
      drift = true,
      cinema = true,
      combat = true,
      pixels = true,
      banners = true,
      avatars = true,
      full_rate = true,
    },
  },
  balanced = {
    desc = "Paced motion, fewer background effects",
    switches = { motion = true, full_rate = false, drift = false },
  },
  battery = {
    desc = "Stop motion, studio and automatic background polling",
    switches = {
      instinct = false,
      motion = false,
      music = false,
      studio = false,
      ci = false,
      reviews = false,
      threads = false,
      drift = false,
      shaders = false,
      cinema = false,
      director = false,
    },
  },
  focus = {
    desc = "No sound, voices or celebrations, the work stays",
    switches = {
      instinct = false,
      sound = false,
      voice = false,
      cinema = false,
      combat = false,
      drift = false,
      pixels = false,
      hearts = false,
      banners = false,
      title = false,
      seasons = false,
      zones = false,
      boss = false,
    },
  },
  pairing = {
    desc = "Quiet and plain for a shared screen",
    switches = {
      instinct = false,
      sound = false,
      voice = false,
      music = false,
      lyrics = false,
      title = false,
      cinema = false,
      combat = false,
      banners = false,
      drift = false,
      pixels = false,
      hearts = false,
      backdrop = false,
      shaders = false,
    },
  },
  demo = {
    desc = "Everything on, for recordings",
    switches = (function()
      local all = {}
      for _, switch in ipairs(M.SWITCHES) do
        -- what waits for you to turn it on belongs to the machine, not to a recording
        if not switch.opt_in then
          all[switch.name] = true
        end
      end
      return all
    end)(),
  },
}

--- Applies a session workspace overlay to the original settings, returning changes and the
--- baseline to restore. Restart-only and pinned switches are never changed by an overlay.
---@param profile string?
---@param current table<string, boolean>
---@param previous table<string, boolean>
---@param pinned table<string, boolean>
---@return table<string, boolean>, table<string, boolean>
function M.workspace(profile, current, previous, pinned)
  local baseline = vim.tbl_extend("force", current, previous)
  local wanted = vim.deepcopy(previous)
  local before = {}
  local spec = profile and M.PROFILES[profile]
  for name, value in pairs(spec and spec.switches or {}) do
    local switch = M.find(name)
    if switch and not switch.restart and not pinned[name] then
      before[name] = baseline[name]
      wanted[name] = value
    end
  end
  return M.changes({ switches = wanted }, current), before
end

--- Reads only recognized profiles keyed by a hashed project path.
---@param data table
---@return table<string, string>
function M.saved_workspaces(data)
  local result = {}
  if type(data) ~= "table" or type(data.profiles) ~= "table" then
    return result
  end
  for key, name in pairs(data.profiles) do
    if
      type(key) == "string"
      and #key == 64
      and key:match("^[a-f0-9]+$")
      and type(name) == "string"
      and M.PROFILES[name]
    then
      result[key] = name
    end
  end
  return result
end

--- Updates one assignment without discarding other editors' assignments.
---@param data table
---@param key string
---@param name string?
---@return table
function M.save_workspace(data, key, name)
  local profiles = M.saved_workspaces(data)
  if #key == 64 and key:match("^[a-f0-9]+$") then
    profiles[key] = name and M.PROFILES[name] and name or nil
  end
  return { version = 1, profiles = profiles }
end

--- The vim.g key a switch lives in.
---@param name string
---@return string
function M.var(name)
  return "yggdrasil_" .. name
end

--- Tells whether a switch is on: on unless set to false, or off until set to true when it is opt in.
---@param g table vim.g or a stand in
---@param name string
---@return boolean
function M.is_on(g, name)
  local switch = M.find(name)
  if switch and switch.opt_in then
    return g[M.var(name)] == true
  end
  return g[M.var(name)] ~= false
end

--- The switch with a name, nil when there is none.
---@param name string
---@return SettingsSwitch|nil
function M.find(name)
  for _, switch in ipairs(M.SWITCHES) do
    if switch.name == name then
      return switch
    end
  end
end

--- The profile names, sorted, so completion and the picker read the same.
---@return string[]
function M.profile_names()
  local names = vim.tbl_keys(M.PROFILES)
  table.sort(names)
  return names
end

--- What startup sets: the saved values of the switches init.lua left alone, so init.lua stays
--- the last word, and the ones init.lua pinned.
---@param saved table the settings state, { switches = { [name] = boolean } }
---@param g table vim.g or a stand in
---@return table<string, boolean> values, table<string, boolean> pinned
function M.startup(saved, g)
  local values, pinned = {}, {}
  for _, switch in ipairs(M.SWITCHES) do
    local set, choice = g[M.var(switch.name)], (saved.switches or {})[switch.name]
    -- a seeded switch set to true only holds this config's default
    if set ~= nil and not (switch.seeded and set == true) then
      pinned[switch.name] = true
    elseif type(choice) == "boolean" then
      values[switch.name] = choice
    end
  end
  return values, pinned
end

--- The settings state with one switch set.
---@param saved table
---@param name string
---@param value boolean
---@return table
function M.set(saved, name, value)
  local next_state = vim.deepcopy(saved)
  next_state.switches = next_state.switches or {}
  next_state.switches[name] = value
  return next_state
end

--- The settings state with a profile worn: its switches set, and what they were before kept so
--- taking it off brings them back. Wearing a second profile keeps the first one's before.
---@param saved table
---@param profile string
---@param current table<string, boolean> every switch as it is now
---@return table|nil next_state nil for an unknown profile
function M.wear(saved, profile, current)
  local wanted = M.PROFILES[profile]
  if not wanted then
    return nil
  end
  local next_state = vim.deepcopy(saved)
  next_state.switches = next_state.switches or {}
  next_state.before = next_state.before or {}
  for name, value in pairs(next_state.before) do
    next_state.switches[name] = value
  end
  for name, value in pairs(wanted.switches) do
    if next_state.before[name] == nil then
      next_state.before[name] = current[name]
    end
    next_state.switches[name] = value
  end
  next_state.profile = profile
  return next_state
end

--- The settings state with the profile taken off and the switches it changed as they were.
---@param saved table
---@return table
function M.take_off(saved)
  local next_state = vim.deepcopy(saved)
  next_state.switches = next_state.switches or {}
  for name, value in pairs(next_state.before or {}) do
    next_state.switches[name] = value
  end
  next_state.before, next_state.profile = nil, nil
  return next_state
end

--- The switches that differ from what a state says, the ones to set now.
---@param saved table
---@param current table<string, boolean>
---@return table<string, boolean>
function M.changes(saved, current)
  local changed = {}
  for name, value in pairs(saved.switches or {}) do
    if current[name] ~= value then
      changed[name] = value
    end
  end
  return changed
end

local function fit(text, width)
  local pad = width - vim.api.nvim_strwidth(text)
  return pad > 0 and text .. string.rep(" ", pad) or text
end

local function label_width()
  local width = 0
  for _, switch in ipairs(M.SWITCHES) do
    width = math.max(width, #switch.name)
  end
  return width
end

local function switch_row(switch, on, pinned, width, cells)
  local mark = on and "●" or "○"
  local tag = pinned and "  init.lua" or (switch.restart and "  next start" or "")
  local desc = switch.desc
  if cells then
    desc = require("yggdrasil.ui.text").fit(desc, cells - width - 7 - #tag)
  end
  local text = ("  %s %s  %s%s"):format(mark, fit(switch.name, width), desc, tag)
  local marks = {
    { 2, 2 + #mark, on and "DiagnosticOk" or "Comment" },
    { 2 + #mark + 1, 2 + #mark + 1 + #switch.name, on and "NormalFloat" or "Comment" },
    { 2 + #mark + 3 + width, #text - #tag, "Comment" },
  }
  if #tag > 0 then
    table.insert(marks, { #text - #tag, #text, "DiagnosticHint" })
  end
  return text, marks
end

--- The panel's lines grouped by GROUPS, their highlights, and the switch on each row.
---@param current table<string, boolean>
---@param pinned table<string, boolean>
---@param cells? integer
---@return string[] lines
---@return table[] marks one list of { start, finish, group } per line
---@return table<integer, string> switch_at
function M.rows(current, pinned, cells)
  local lines, marks, switch_at = {}, {}, {}
  local width = label_width()
  for index, group in ipairs(M.GROUPS) do
    if index > 1 then
      table.insert(lines, "")
      table.insert(marks, {})
    end
    table.insert(lines, " " .. group)
    table.insert(marks, { { 1, 1 + #group, "Title" } })
    for _, switch in ipairs(M.SWITCHES) do
      if switch.group == group then
        local text, line_marks =
          switch_row(switch, current[switch.name], pinned[switch.name], width, cells)
        table.insert(lines, text)
        table.insert(marks, line_marks)
        switch_at[#lines] = switch.name
      end
    end
  end
  return lines, marks, switch_at
end

--- The footer: the profile worn and the keys.
---@param profile string|nil
---@return string
function M.footer(profile)
  local worn = profile and ("profile " .. profile .. " · ") or ""
  return (" %s<CR> flip · p profile · q close "):format(worn)
end

return M
