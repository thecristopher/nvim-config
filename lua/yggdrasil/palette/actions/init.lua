-- What the command palette lists. Pure data plus the text each row shows, so it can be tested.
local M = {}

---@class PaletteEntry
---@field icon string
---@field name string
---@field desc string
---@field key? string the mapping that does the same, shown so it sticks
---@field cmd? string ex command the entry runs
---@field feed? string a mapping the entry presses instead of running a command

---@type PaletteEntry[]
M.ENTRIES = {
  {
    icon = "󰈙",
    name = "User guide",
    desc = "Daily workflows, keys and module reference",
    cmd = "YggGuide",
  },
  {
    icon = "󰐊",
    name = "Companion motion",
    desc = "Finite expression study, starting with Aelith",
    cmd = "CompanionMotion",
  },
  {
    icon = "󰐊",
    name = "Companion Studio",
    desc = "Inspect expressions, frames and timing",
    cmd = "CompanionStudio",
  },
  {
    icon = "󰐊",
    name = "Night owl",
    desc = "Preview blinking and breathing in terminal cells",
    cmd = "CompanionOwl",
  },
  {
    icon = "󰓎",
    name = "Jira",
    desc = "Assigned issues and project travel",
    key = "<leader>jJ",
    cmd = "Jira",
  },
  {
    icon = "󰍉",
    name = "Tickets",
    desc = "Find any ticket and choose what to do with it",
    key = "<leader>jT",
    cmd = "Ticket",
  },
  {
    icon = "\u{F06D0}",
    name = "Character UI",
    desc = "Preview the character's editor surfaces",
    cmd = "YggUiPreview",
  },
  {
    icon = "󰓅 ",
    name = "Spirit Operations",
    desc = "Monitor and compare worktrees across projects",
    key = "<leader>jO",
    cmd = "SpiritOps",
  },
  {
    icon = "󰚩 ",
    name = "Spirit Summons",
    desc = "Isolated Claude and Codex worktrees",
    key = "<leader>jg",
    cmd = "SpiritSummons",
  },
  {
    icon = "󰅚 ",
    name = "Boss Rush",
    desc = "Project errors and warnings",
    cmd = "BossRush",
    key = "<leader>cB",
  },
  {
    icon = "󰋚 ",
    name = "Time Travel",
    desc = "History of the current function",
    cmd = "TimeTravel",
    key = "<leader>cT",
  },
  {
    icon = "󰔱 ",
    name = "Skill Tree",
    desc = "Practice Vim motions",
    cmd = "SkillTree",
    key = "<leader>jS",
  },
  {
    icon = "󰊢 ",
    name = "Git provider",
    desc = "Choose Claude or Codex per operation",
    cmd = "YggProvider",
  },
  { icon = "󰕾 ", name = "Mixer", desc = "Voice and sound channel levels", cmd = "YggMixer" },
  {
    icon = "󰓅 ",
    name = "Performance",
    desc = "Startup and module timings",
    cmd = "YggPerformance",
    key = "<leader>jP",
  },
  { icon = "󰝚 ", name = "Soundtrack", desc = "Music and development recap", cmd = "YggWrapped" },
  { icon = "󰝚 ", name = "Music Center", desc = "Library and playback", cmd = "MusicCenter" },
  {
    icon = "󰝚 ",
    name = "Companion music",
    desc = "Shared songs and memories",
    cmd = "CompanionMusic",
  },
  { icon = "󰝚 ", name = "Music history", desc = "Recently played songs", cmd = "MusicHistory" },
  {
    icon = "󰋑 ",
    name = "Companion",
    desc = "Preview a character expression",
    cmd = "Companion ",
  },
  {
    icon = "󰋑 ",
    name = "Dialogue",
    desc = "Choose compact, immersive or cinematic dialogue",
    cmd = "YggDialogue",
  },
  { icon = "󰆋 ", name = "Memories", desc = "Companion milestones", cmd = "YggMemories" },
  { icon = "󰚩 ", name = "Agents", desc = "Inspect provider activity", cmd = "YggAgents" },
  {
    icon = "󰚩 ",
    name = "Skills",
    desc = "Prepare a skill in Claude or Codex",
    cmd = "YggSkill",
    key = "<leader>js",
  },
  {
    icon = "󰓩 ",
    name = "Quest files",
    desc = "Quest files",
    cmd = "QuestFiles",
    key = "<leader>pq",
  },
  {
    icon = "󰓩 ",
    name = "Workspace layout",
    desc = "Workspace layout",
    cmd = "YggLayout",
    key = "<leader>pl",
  },
  {
    icon = "󰓩 ",
    name = "Preview file",
    desc = "Preview file",
    cmd = "YggPreview",
    key = "<leader>bv",
  },
  {
    icon = "󰓩 ",
    name = "Keep preview",
    desc = "Keep preview",
    cmd = "YggKeep",
    key = "<leader>bk",
  },
  { icon = "󰓩 ", name = "Agent draft", desc = "Draft in Claude or Codex", cmd = "PromptEdit" },
  {
    icon = "󰓩 ",
    name = "Workspace",
    desc = "Projects by ticket",
    cmd = "YggWorkspace",
    key = "<leader>jW",
  },
  {
    icon = "󰮫 ",
    name = "HUD",
    desc = "Open the dashboard",
    key = "<leader>jh",
    cmd = "Hud",
  },
  { icon = "󰮫 ", name = "Atlas", desc = "Switch to the Atlas HUD", cmd = "YggHUD atlas" },
  {
    icon = "◆ ",
    name = "Quests",
    desc = "Select a ticket or review",
    cmd = "Quest",
    key = "<leader>pa",
  },
  {
    icon = "◆ ",
    name = "Next quest step",
    desc = "Continue this ticket",
    cmd = "QuestNext",
    key = "<leader>pn",
  },
  {
    icon = "󰆋 ",
    name = "Storage",
    desc = "Inspect retention and create backups",
    cmd = "YggStorage",
  },
  {
    icon = "󰮫 ",
    name = "Classic HUD",
    desc = "Restore the original franchise layout",
    cmd = "YggHUD classic",
  },
  {
    icon = "󰊢 ",
    name = "Travel",
    desc = "Pick a repo and travel there",
    key = "<leader>fp",
    cmd = "Repos",
  },
  {
    icon = "󰝰 ",
    name = "Browse folders",
    desc = "Walk folders with hjkl",
    cmd = "BrowseFolders",
  },
  {
    icon = "󰕰 ",
    name = "Map",
    desc = "Folders as rooms, red with errors left",
    key = "<leader>jm",
    cmd = "Map",
  },
  {
    icon = "󰙨 ",
    name = "Trial",
    desc = "Run the whole test suite",
    key = "<leader>TT",
    cmd = "Trial",
  },
  {
    icon = "󰓛 ",
    name = "Progress",
    desc = "Inspect operations, logs and diagnostics",
    cmd = "YggProgress",
  },
  { icon = "󰓛 ", name = "Project task", desc = "Run a project task", cmd = "YggTask" },
  {
    icon = "󰓛 ",
    name = "Task history",
    desc = "Inspect or cancel project tasks",
    cmd = "YggTasks",
  },
  {
    icon = "󰍉 ",
    name = "Review",
    desc = "Claude reviews a PR's diff",
    key = "<leader>pr",
    cmd = "Review",
  },
  {
    icon = "󰓎 ",
    name = "Queue",
    desc = "Ask Jira and GitHub again, then show what comes next",
    cmd = "Queue",
  },
  {
    icon = "󰃭 ",
    name = "Desk",
    desc = "Open the manager desk artifact",
    key = "<leader>jd",
    cmd = "Desk",
  },
  {
    icon = "󰌆 ",
    name = "Login",
    desc = "Run the day's logins (SSO, registries)",
    key = "<leader>cL",
    cmd = "Login",
  },
  {
    icon = "󰑮 ",
    name = "CI",
    desc = "Open the branch's CI run",
    key = "<leader>gi",
    cmd = "CI",
  },
  {
    icon = "󰈈 ",
    name = "Reviews",
    desc = "PRs waiting on your review",
    key = "<leader>gr",
    cmd = "Reviews",
  },
  {
    icon = "󰈈 ",
    name = "Sync PR review",
    desc = "Apply your latest published decision to Jira",
    cmd = "ReviewSync",
  },
  {
    icon = "󰃰 ",
    name = "Standup",
    desc = "Draft the daily standup from git and gh",
    key = "<leader>gy",
    cmd = "Standup",
  },
  {
    icon = "󰍩 ",
    name = "Threads",
    desc = "Open review threads of the PR",
    key = "<leader>mc",
    cmd = "Threads",
  },
  {
    icon = "󰯈 ",
    name = "Bestiary",
    desc = "The foes felled in this repo",
    key = "<leader>jb",
    cmd = "Bestiary",
  },
  {
    icon = "󰒓 ",
    name = "Settings",
    desc = "Every switch in one panel",
    key = "<leader>jo",
    cmd = "Yggdrasil",
  },
  {
    icon = "󰏘 ",
    name = "Profile",
    desc = "Focus, pairing or demo in one go",
    key = "<leader>jp",
    cmd = "Yggdrasil profile",
  },
  {
    icon = "󰉋 ",
    name = "Workspace Profile",
    desc = "Choose a session profile for this project",
    cmd = "YggWorkspaceProfile pick",
  },
  {
    icon = "󱎫 ",
    name = "Expedition",
    desc = "A quiet focus block with its own rank",
    key = "<leader>je",
    cmd = "Expedition",
  },
  {
    icon = "󰃭 ",
    name = "Chronicle",
    desc = "The weeks you fought, as a grid",
    key = "<leader>jc",
    cmd = "Chronicle",
  },
  {
    icon = "󰔸 ",
    name = "Feats",
    desc = "Every feat, unlocked or locked",
    key = "<leader>ja",
    cmd = "Feats",
  },
  {
    icon = "󰖘 ",
    name = "Season",
    desc = "Bring a season for this session",
    cmd = "Season ",
  },
  {
    icon = "󰃭 ",
    name = "Wrapped",
    desc = "The year card, saved as a PNG with s",
    key = "<leader>jw",
    cmd = "Wrapped",
  },
  {
    icon = "󰙅 ",
    name = "Concepts",
    desc = "back-to-basics concepts as a map",
    key = "<leader>kC",
    cmd = "BtbConcepts",
  },
  {
    icon = "󰊠 ",
    name = "Phantom",
    desc = "Who wrote this line",
    key = "<leader>gw",
    cmd = "Phantom",
  },
  {
    icon = "󰏫 ",
    name = "Inscribe",
    desc = "Leave a message on this line",
    key = "<leader>mw",
    cmd = "Inscribe",
  },
  {
    icon = "󰏫 ",
    name = "Inscriptions",
    desc = "Every message left in this repo",
    key = "<leader>ml",
    cmd = "Inscriptions",
  },
  {
    icon = "󰄀 ",
    name = "Snapshot",
    desc = "The buffer as a PNG card",
    key = "<leader>cp",
    cmd = "Snapshot",
  },
  {
    icon = "󰏘 ",
    name = "Region",
    desc = "Choose this week's region",
    key = "<leader>jr",
    cmd = "Region",
  },
  {
    icon = "󰹉 ",
    name = "Portrait",
    desc = "Choose the region's photo",
    key = "<leader>ji",
    cmd = "Portrait",
  },
  {
    icon = "󰖔 ",
    name = "Daylight",
    desc = "Hold a phase of the day or follow the hour",
    key = "<leader>jl",
    cmd = "Daylight",
  },
  {
    icon = "󰋑 ",
    name = "Approval",
    desc = "How the week's character feels about you",
    cmd = "Approval",
  },
  {
    icon = "󰓥 ",
    name = "Ladder",
    desc = "The week's bosses, your health and today's deaths",
    cmd = "Ladder",
  },
  {
    icon = "󰯉 ",
    name = "Franchise",
    desc = "Choose this week's world",
    key = "<leader>jf",
    cmd = "Franchise",
  },
  {
    icon = "󰂵 ",
    name = "Opacity",
    desc = "Terminal opacity, Kitty and Ghostty",
    key = "<leader>uo",
    cmd = "Opacity",
  },
  {
    icon = "󰎈 ",
    name = "Now playing",
    desc = "Cover, lyrics and controls",
    key = "<leader>o",
    cmd = 'lua require("yggdrasil.music").open()',
  },
  {
    icon = "󰑮 ",
    name = "Lesson",
    desc = "Train with the coach",
    key = "<leader>kk",
    cmd = "Btb lesson",
  },
  {
    icon = "󰂺 ",
    name = "Lesson library",
    desc = "Every lesson fought so far",
    key = "<leader>kb",
    cmd = "Btb lessons",
  },
  { icon = "󰒲 ", name = "Rest", desc = "Rest now instead of after idling", cmd = "Rest" },
  {
    icon = "󱜸 ",
    name = "Codex fullscreen",
    desc = "Toggle Codex between the whole editor and the side panel",
    key = "<leader>aoF",
    cmd = "CodexFullscreen",
  },
  {
    icon = "󱜸 ",
    name = "Claude fullscreen",
    desc = "Claude takes the whole editor, again to put the layout back",
    key = "<leader>acF",
    cmd = "ClaudeFullscreen",
  },
  {
    icon = "󱜸 ",
    name = "Claude",
    desc = "Summon Claude's panel beside your code",
    key = "<leader>acc",
    cmd = "Summon",
  },
  {
    icon = "󰏫 ",
    name = "Claude: prompt",
    desc = "Write a long prompt for Claude in a float",
    key = "<leader>aci",
    cmd = "Forge",
  },
  {
    icon = "󱙝 ",
    name = "Claude: trail",
    desc = "Walk the lines Claude changed this turn",
    key = "<leader>acj",
    cmd = "Trail",
  },
  {
    icon = "󰊕 ",
    name = "Claude: this function",
    desc = "Send the function under the cursor to Claude",
    key = "<leader>acl",
    feed = "<leader>acl",
  },
  {
    icon = "󰅚 ",
    name = "Claude: fix diagnostics",
    desc = "Type an ask to fix this buffer's diagnostics into Claude",
    key = "<leader>ace",
    feed = "<leader>ace",
  },
  {
    icon = "󰑐 ",
    name = "Claude: resume",
    desc = "Pick a past conversation when Claude starts",
    key = "<leader>acr",
    cmd = "ClaudeCode --resume",
  },
  {
    icon = "󰧑 ",
    name = "Codex",
    desc = "Open Codex beside the code",
    key = "<leader>aoo",
    feed = "<leader>aoo",
  },
  {
    icon = "󰩨 ",
    name = "Resize",
    desc = "Move the current window's borders with hjkl",
    key = "<leader>sw",
    cmd = "Resize",
  },
  {
    icon = "󰕮 ",
    name = "Reset layout",
    desc = "Tree and Claude at their defaults, the rest equal",
    key = "<leader>se",
    cmd = "ResizeReset",
  },
  { icon = "󰐅 ", name = "Opening", desc = "The World Tree opening", cmd = "Opening" },
  { icon = "󰔟 ", name = "Title", desc = "The franchise title screen", cmd = "Title" },
  { icon = "󰛐 ", name = "Boss", desc = "Toggle boss fights", key = "<leader>ub", cmd = "Boss" },
  { icon = "󰖨 ", name = "Fog", desc = "Walk through a fog wall", cmd = "Fog" },
  {
    icon = "󰐊 ",
    name = "Motion",
    desc = "Toggle animations",
    key = "<leader>um",
    cmd = "Motion",
  },
  {
    icon = "󰛨 ",
    name = "Lantern",
    desc = "Only the lines around the cursor in the light",
    key = "<leader>ul",
    cmd = "Lantern",
  },
  { icon = "󰕾 ", name = "Sound", desc = "Preview a sound", cmd = "Sound " },
  {
    icon = "󰍬 ",
    name = "Voice",
    desc = "Voice studio: status, stats, live, local, write, last, ban, export",
    cmd = "Voice ",
  },
  {
    icon = "󰐊 ",
    name = "Cutscene",
    desc = "Preview the scene of a commit or a PR",
    cmd = "Cutscene ",
  },
  { icon = "󰀦 ", name = "Banner", desc = "Show a banner", cmd = "Banner " },
  { icon = "󰋩 ", name = "Pixel", desc = "Preview the region's 8 bit sprite", cmd = "Pixel" },
  {
    icon = "󰌌 ",
    name = "Instinct",
    desc = "Show contextual hints",
    cmd = "Instinct",
    key = "<leader>uh",
  },
  {
    icon = "󰌌 ",
    name = "Keymap inspector",
    desc = "Inspect effective mappings",
    cmd = "YggKeys",
  },
  { icon = "󰑓 ", name = "Rescan repos", desc = "Look for new repos now", cmd = "ReposRescan" },
  {
    icon = "󰝰 ",
    name = "Open folder",
    desc = "Open a folder, repos travel there",
    cmd = "OpenFolder",
  },
  { icon = "󰎈 ", name = "Music", desc = "Play/pause, next or previous", cmd = "Music " },
  {
    icon = "󰯾 ",
    name = "Training path",
    desc = "Every track as a chain of levels",
    cmd = "BtbPath",
  },
  {
    icon = "󰅩 ",
    name = "Desk: implement",
    desc = "Implement an analyzed ticket by its KEY",
    cmd = "DeskImplement ",
  },
  {
    icon = "󰍉 ",
    name = "Desk: review",
    desc = "Review the open PR of a ticket by its KEY",
    cmd = "DeskReview ",
  },
  {
    icon = "󰌌 ",
    name = "Insert trace",
    desc = "Log every exit from insert mode",
    cmd = "InsertTrace",
  },
  {
    icon = "󰚩 ",
    name = "Copilot: sign in",
    desc = "Sign in to GitHub Copilot",
    cmd = "Copilot auth",
  },
  {
    icon = "󰚩 ",
    name = "Copilot: status",
    desc = "Is Copilot signed in and on",
    cmd = "Copilot status",
  },
  { icon = "󰏗 ", name = "Lazy", desc = "Plugins: update, sync, profile", cmd = "Lazy" },
  {
    icon = "󰏗 ",
    name = "Plugin audit",
    desc = "Inspect installed plugin pins",
    cmd = "YggPlugins",
  },
  { icon = "󰣪 ", name = "Mason", desc = "Language servers and tools", cmd = "Mason" },
  {
    icon = "󰀦 ",
    name = "Trouble",
    desc = "Every diagnostic of the project",
    cmd = "Trouble diagnostics toggle",
  },
}

-- commands defined in lua/yggdrasil that stay out of the palette on purpose, each with its reason
M.UNLISTED = {}

---Reads the command names a Lua source defines with nvim_create_user_command.
---@param source string file contents
---@return string[]
function M.command_names(source)
  local names = {}
  for name in source:gmatch('nvim_create_user_command%(%s*"([%w]+)"') do
    table.insert(names, name)
  end
  return names
end

---The commands that neither have a palette row nor are unlisted on purpose.
---@param names string[] from M.command_names
---@param entries PaletteEntry[]
---@param unlisted table<string, string> name -> reason
---@return string[]
function M.missing_commands(names, entries, unlisted)
  local listed = {}
  for _, entry in ipairs(entries) do
    local first = entry.cmd and entry.cmd:match("^(%S+)")
    if first then
      listed[first] = true
    end
  end
  local missing = {}
  for _, name in ipairs(names) do
    if not listed[name] and not unlisted[name] then
      table.insert(missing, name)
    end
  end
  return missing
end

---Whether an entry still needs arguments, so it goes to the command line instead of running.
---@param entry PaletteEntry
---@return boolean
function M.wants_args(entry)
  return entry.cmd ~= nil and entry.cmd:sub(-1) == " "
end

local DEFAULT_ICON = "󰌌 "

---The curated entries plus a row for every leader binding they do not already show, so the
---palette reaches every key in the leader map.
---@param entries PaletteEntry[]
---@param bindings LeaderBinding[]
---@param group_of fun(key: string): LeaderGroup|nil
---@return PaletteEntry[]
function M.with_bindings(entries, bindings, group_of)
  local shown = {}
  for _, entry in ipairs(entries) do
    if entry.key then
      shown[entry.key] = true
    end
  end
  local all = vim.list_extend({}, entries)
  for _, binding in ipairs(bindings) do
    local lhs = "<leader>" .. binding.key
    local normal = binding.mode == nil or binding.mode == "n"
    if normal and binding.key ~= "<leader>" and not shown[lhs] then
      shown[lhs] = true
      local group = group_of(binding.key)
      local icon = binding.icon or (group and group.icon)
      table.insert(all, {
        icon = icon and (icon.icon .. " ") or DEFAULT_ICON,
        name = binding.desc,
        desc = group and group.name or "leader",
        key = lhs,
        feed = lhs,
      })
    end
  end
  return all
end

---The text the picker matches on: name, what it does and its key.
---@param entry PaletteEntry
---@return string
function M.search_text(entry)
  return table.concat({ entry.name, entry.desc, entry.key or "" }, " ")
end

-- the widest a column may grow, so one long description never pushes every key off screen
M.MAX_NAME = 22
M.MAX_DESC = 42

---How wide the name, description and key columns are, name and description capped.
---@param entries PaletteEntry[]
---@return { name: integer, desc: integer, key: integer }
function M.column_widths(entries)
  local widths = { name = 0, desc = 0, key = 0 }
  for _, entry in ipairs(entries) do
    widths.name = math.max(widths.name, vim.fn.strdisplaywidth(entry.name))
    widths.desc = math.max(widths.desc, vim.fn.strdisplaywidth(entry.desc))
    widths.key = math.max(widths.key, vim.fn.strdisplaywidth(entry.key or ""))
  end
  widths.name = math.min(widths.name, M.MAX_NAME)
  widths.desc = math.min(widths.desc, M.MAX_DESC)
  return widths
end

--- Reserve the shortcut before fitting a description into the remaining cells.
---@param widths table
---@param cells integer
---@return integer, integer
function M.columns(widths, cells)
  local room = math.max(1, cells - widths.key - 8)
  local name = math.min(widths.name, room)
  local desc = math.min(widths.desc, room - name - 2)
  return name, desc >= 8 and desc or 0
end

-- the icon, the gaps between columns and the picker's own frame around the rows
local ROW_CHROME = 2 + 2 + 2 + 6

---How wide the palette window has to be to show every column, never wider than the screen.
---@param widths { name: integer, desc: integer, key: integer }
---@param columns integer the editor's width
---@return integer
function M.window_width(widths, columns)
  return math.min(widths.name + widths.desc + widths.key + ROW_CHROME, columns - 4)
end

---Fits text to a column: cut with an ellipsis when too long, padded with spaces when short.
---@param text string
---@param width integer display cells
---@return string
function M.fit(text, width)
  local cells = vim.fn.strdisplaywidth(text)
  if cells <= width then
    return text .. (" "):rep(width - cells)
  end
  local cut = vim.fn.strcharpart(text, 0, width - 1)
  while vim.fn.strdisplaywidth(cut) > width - 1 do
    cut = vim.fn.strcharpart(cut, 0, vim.fn.strchars(cut) - 1)
  end
  return cut .. "…" .. (" "):rep(width - 1 - vim.fn.strdisplaywidth(cut))
end

return M
