-- Checks a franchise has everything the config reads from it, so a new one fails loudly in
-- :checkhealth instead of quietly mid session. Pure logic only.
local themes = require("yggdrasil.themes.actions")
local voice = require("yggdrasil.voice.actions")

local M = {}

M.SLOTS = {
  "base",
  "mantle",
  "crust",
  "surface0",
  "surface1",
  "surface2",
  "overlay0",
  "overlay1",
  "overlay2",
  "subtext0",
  "subtext1",
  "text",
  "yellow",
  "peach",
  "green",
  "teal",
  "lavender",
  "mauve",
  "red",
  "maroon",
  "rosewater",
  "flamingo",
  "blue",
  "sapphire",
  "sky",
  "pink",
}

M.BANNERS = { "felled", "great", "died", "grace", "cleansed" }
M.MECHANICS = { "travel", "boss", "status", "rest", "summon", "context", "aura" }
-- what the Claude panel's crown draws, see yggdrasil/summon
M.CLAUDE_GLYPHS = { "crew", "trail", "context", "meter", "modes" }
M.CLAUDE_MODES = { "default", "plan", "accept", "bypass" }
M.SKIN = {
  "border",
  "ornament",
  "statusline",
  "tabs",
  "signs",
  "dashboard",
  "title",
  "music",
  "picker",
  "cmdline",
  "icons",
  "cursor",
  "glyphs",
  "tree",
  "syntax",
  "combat",
}
-- what yggdrasil/combat draws, see each lore's skin.combat
M.COMBAT = { "lockon", "reticle", "parry", "rewind", "seal", "relic" }
-- what an optional skin.signature needs, see yggdrasil/signature
M.SIGNATURE = { "name", "color", "monogram", "kiss" }
M.LOCKONS = { "reticle", "laser" }
-- what yggdrasil/chrome reads: the mode names, the command line, the preview and the notification titles
M.CHROME = { "modes", "cmdline", "search", "examine", "history", "notify", "tree" }
M.CHROME_MODES = { "normal", "insert", "visual", "replace", "command", "terminal" }
M.CHROME_LEVELS = { "info", "warn", "error", "debug", "trace" }
-- what the now playing panel reads, its looks from the skin and its words from the lore
M.MUSIC_SKIN = { "bar", "divider", "sung" }
-- one glyph per diagnostic and notification level, see yggdrasil/skin
M.ICONS = { "error", "warn", "info", "hint", "debug", "trace" }
-- the small marks yggdrasil/skin/glyphs pushes into options and plugins
M.GLYPHS = {
  "indent",
  "scope",
  "list",
  "fold",
  "diff",
  "prompt",
  "keys",
  "scrollbar",
  "spinner",
  "eob",
  "split",
}
-- what the explorer reads: guides, expanders, folders, the marks on files and the rooms
M.TREE = {
  "indent",
  "last",
  "collapsed",
  "expanded",
  "folder",
  "thread",
  "message",
  "left",
  "cleared",
}
M.MUSIC_WORDS = { "title", "loading", "missing", "instrumental", "now_playing" }
M.LISTS = { "hub_messages", "message_templates", "places", "item_categories" }
-- back-to-basics reads the names the HUD gives the drills, the coach is the region's character
M.COACH = { "training", "lessons", "onsite", "concepts", "hint", "buy", "leave" }
-- the words of the modules that follow the work around the code: CI, review threads, conflicts,
-- the bestiary, focus blocks and the chronicle
M.QUESTS = {
  ci = { "running", "passed", "failed" },
  threads = { "title", "resolved", "none", "no_pr" },
  conflict = { "boss", "left" },
  bestiary = { "title", "empty", "enemies" },
  expedition = { "name", "started", "ended" },
  chronicle = { "title", "year" },
  trophies = { "title", "felled", "rank", "days", "streak", "empty", "unlocked", "cycle", "feats" },
}

-- what the HUD reads from lore.hud: a world name for every hub key (see yggdrasil/hud/keys), a category
-- for every kind of item, the trophies' icons, and what each view names its tabs and stats
M.HUD_KEYS =
  { "f", "g", "r", "p", "e", "o", "n", "s", "t", "i", "D", "c", "b", "d", "L", "m", "q", "a" }
M.HUD_KEY_FIELDS = { "name", "slot", "desc" }
M.HUD_KINDS = {
  "action",
  "recent",
  "branch",
  "stash",
  "message",
  "region",
  "franchise",
  "project",
  "room",
  "change",
  "exit",
  "trophy",
  "lesson",
}
M.HUD_TROPHY_ICONS = { "title", "felled", "rank", "days", "streak" }
local RAIL_TABS = { "tools", "recent", "keys", "messages", "regions" }
local RAIL_ICONS = { "tools", "recent", "keys", "messages", "regions", "lessons", "trophies" }
M.HUD_VIEWS = {
  roundtable = {
    tabs = RAIL_TABS,
    tab_icons = RAIL_ICONS,
    stats = { "level", "runes", "vigor", "mind", "endurance", "arcane" },
    words = { "used" },
  },
  inventory = {
    tabs = { "item", "keys", "box", "file", "map", "exit" },
    stats = { "fine", "caution", "danger", "ribbons" },
  },
}

M.WORDS = {
  "traveler",
  "hub",
  "sites",
  "site",
  "sites_found",
  "no_sites",
  "rise",
  "choose_region",
  "region_prompt",
  "phantom",
  "past_self",
  "salute",
  "motion_on",
  "motion_off",
  "map",
  "arts",
}

-- words only some mechanics read, so a franchise pays for what it plays
M.MECHANIC_WORDS = {
  { mechanic = "rest", value = "typewriter", words = { "ink_ribbons", "typewriter" } },
  { mechanic = "rest", value = "embers", words = { "grace_menu" } },
  { mechanic = "travel", value = "door", words = { "loading" } },
  { mechanic = "rest", value = "world_tree", words = { "resting", "back_soon", "grace_menu" } },
  { mechanic = "ranking", value = true, words = { "last_run", "rank", "saves", "fixes" } },
}

-- every version a mechanic or a skin piece can name, each one a module or a view that exists
M.CHOICES = {
  {
    table = "mechanics",
    key = "travel",
    label = "mechanics",
    values = { "fog", "door", "portal" },
  },
  {
    table = "mechanics",
    key = "boss",
    label = "mechanics",
    values = { "duel", "stalker" },
  },
  {
    table = "mechanics",
    key = "status",
    label = "mechanics",
    values = { "grace", "ecg", "heartbeat" },
  },
  {
    table = "mechanics",
    key = "rest",
    label = "mechanics",
    values = { "embers", "typewriter", "world_tree" },
  },
  {
    table = "mechanics",
    key = "summon",
    label = "mechanics",
    values = { "sign", "radio" },
  },
  {
    table = "mechanics",
    key = "context",
    label = "mechanics",
    values = { "estus", "typewriter" },
  },
  {
    table = "mechanics",
    key = "aura",
    label = "mechanics",
    values = { "breath", "ecg" },
  },
  {
    table = "mechanics",
    key = "finisher",
    label = "mechanics",
    values = { "fists", "moonlight", "soulsword" },
  },
  {
    table = "skin",
    key = "dashboard",
    label = "skin",
    values = { "roundtable", "inventory" },
  },
  {
    table = "skin",
    key = "picker",
    label = "skin",
    values = { "grace", "inventory", "default" },
  },
}
M.TITLE_STYLES = { "shimmer", "drip" }
-- how a banner sits on the screen, see yggdrasil/banner/actions
M.BANNER_LOOKS = require("yggdrasil.banner.actions").LOOKS
-- the borders every plugin that frames a float accepts: nvim takes "bold" too, but nvim-ufo
-- refuses it and fails to load
M.BORDERS = { "rounded", "double", "single", "solid", "shadow", "none" }

local function unknown_choice(value, values, name, problems)
  if value ~= nil and not vim.tbl_contains(values, value) then
    table.insert(
      problems,
      ("%s is %s, it must be one of %s"):format(name, tostring(value), table.concat(values, ", "))
    )
  end
end

-- a world may only bring mechanics that exist
local function check_world(name, world, problems)
  for _, choice in ipairs(M.CHOICES) do
    if choice.table == "mechanics" then
      local value = (world.mechanics or {})[choice.key]
      local label = ("universes.%s.mechanics.%s"):format(name, choice.key)
      unknown_choice(value, choice.values, label, problems)
    end
  end
end

-- whether the lore or any world of its route plays a mechanic this way
local function plays(lore, mechanic, value)
  if (lore.mechanics or {})[mechanic] == value then
    return true
  end
  for _, world in pairs(lore.universes or {}) do
    if (world.mechanics or {})[mechanic] == value then
      return true
    end
  end
  return false
end

local function check_choices(lore, problems)
  for _, choice in ipairs(M.CHOICES) do
    local value = (lore[choice.table] or {})[choice.key]
    unknown_choice(value, choice.values, choice.label .. "." .. choice.key, problems)
  end
  for name, world in pairs(lore.universes or {}) do
    check_world(name, world, problems)
  end
  local title = (lore.skin or {}).title or {}
  unknown_choice(title.style, M.TITLE_STYLES, "skin.title.style", problems)
  unknown_choice((lore.skin or {}).border, M.BORDERS, "skin.border", problems)
  for name, style in pairs(lore.banner_styles or {}) do
    unknown_choice(style.look, M.BANNER_LOOKS, "banner_styles." .. name .. ".look", problems)
  end
end

-- every line of lua/yggdrasil/franchise/lines.lua, said in the franchise's own words
local function check_lines(lore, problems)
  local keys = vim.tbl_keys(require("yggdrasil.franchise.lines"))
  table.sort(keys)
  for _, key in ipairs(keys) do
    local line = (lore.lines or {})[key]
    if line == nil or line == "" or (type(line) == "table" and #line == 0) then
      table.insert(problems, ("lines[%q] is missing"):format(key))
    end
  end
end

local function missing_keys(tbl, keys, label, problems)
  for _, key in ipairs(keys) do
    if tbl == nil or tbl[key] == nil then
      table.insert(problems, ("%s.%s is missing"):format(label, key))
    end
  end
end

local function check_words(lore, problems)
  missing_keys(lore.words, M.WORDS, "words", problems)
  for _, rule in ipairs(M.MECHANIC_WORDS) do
    if plays(lore, rule.mechanic, rule.value) then
      missing_keys(lore.words, rule.words, "words", problems)
    end
  end
end

local function check_music(lore, problems)
  if lore.skin and lore.skin.icons then
    missing_keys(lore.skin.icons, M.ICONS, "skin.icons", problems)
  end
  if lore.skin and lore.skin.glyphs then
    missing_keys(lore.skin.glyphs, M.GLYPHS, "skin.glyphs", problems)
  end
  if lore.skin and lore.skin.tree then
    missing_keys(lore.skin.tree, M.TREE, "skin.tree", problems)
  end
  if lore.skin and lore.skin.music then
    missing_keys(lore.skin.music, M.MUSIC_SKIN, "skin.music", problems)
  end
  if lore.music then
    missing_keys(lore.music, M.MUSIC_WORDS, "music", problems)
  end
end

-- the crown over Claude's panel draws these, a missing one would leave a hole in it
local function check_claude(lore, problems)
  local glyphs = (lore.claude or {}).glyphs
  missing_keys(glyphs, M.CLAUDE_GLYPHS, "claude.glyphs", problems)
  if glyphs then
    missing_keys(glyphs.meter, { "full", "empty" }, "claude.glyphs.meter", problems)
    missing_keys(glyphs.modes, M.CLAUDE_MODES, "claude.glyphs.modes", problems)
  end
end

-- the flourishes yggdrasil/combat draws, four corners for the reticle and a glyph at least for a fold
local function check_combat(lore, problems)
  local combat = (lore.skin or {}).combat
  missing_keys(combat, M.COMBAT, "skin.combat", problems)
  unknown_choice((combat or {}).lockon, M.LOCKONS, "skin.combat.lockon", problems)
  if combat and #(combat.reticle or {}) ~= 4 then
    table.insert(problems, "skin.combat.reticle needs four corners")
  end
  if combat and #(combat.seal or {}) == 0 then
    table.insert(problems, "skin.combat.seal is empty")
  end
end

-- the signature is optional, but one that is there needs every piece yggdrasil/signature reads
local function check_signature(lore, problems)
  local signature = (lore.skin or {}).signature
  if not signature then
    return
  end
  missing_keys(signature, M.SIGNATURE, "skin.signature", problems)
  if signature.color and not tostring(signature.color):match("^#%x%x%x%x%x%x$") then
    table.insert(problems, "skin.signature.color must be #RRGGBB")
  end
end

local function check_chrome(lore, problems)
  missing_keys(lore.chrome, M.CHROME, "chrome", problems)
  if lore.chrome then
    missing_keys(lore.chrome.modes, M.CHROME_MODES, "chrome.modes", problems)
    missing_keys(lore.chrome.notify, M.CHROME_LEVELS, "chrome.notify", problems)
  end
end

-- the syntax signature: every role names a color the region has, the roles that carry the code's
-- structure read apart from the error color, and comments stay readable without shouting
local function check_syntax(lore, region, problems)
  local syntax = (lore.skin or {}).syntax
  if type(syntax) ~= "table" then
    return
  end
  local p = region.palette
  for role, spec in pairs(syntax) do
    if type(spec) == "table" and spec.color and not themes.known_color(spec.color, p) then
      table.insert(
        problems,
        ("skin.syntax.%s names %s, no color of %s"):format(role, spec.color, region.name)
      )
    end
  end
  local painted = themes.syntax(p, syntax)
  for _, role in ipairs({ "keyword", "function", "type" }) do
    if not themes.apart_from_error(p, painted[role].fg) then
      table.insert(problems, ("%s %s looks like its error color"):format(region.name, role))
    end
  end
  local tints = themes.derive(p)
  local comment = themes.contrast(tints.comment, tints.cursorline_insert)
  if
    comment < themes.COMMENT_CONTRAST
    or comment >= themes.contrast(p.subtext0, tints.cursorline_insert)
  then
    table.insert(
      problems,
      ("%s comments contrast %.2f on the insert cursor line, keep them at %.1f or more and under the parameters"):format(
        region.name,
        comment,
        themes.COMMENT_CONTRAST
      )
    )
  end
end

-- the words, tabs and stats the HUD view of the dashboard needs
local function check_hud_view(hud, dashboard, problems)
  local view = M.HUD_VIEWS[dashboard]
  if not view then
    return
  end
  for _, key in ipairs({ "tabs", "tab_icons", "stats" }) do
    if view[key] then
      missing_keys(hud[key], view[key], "hud." .. key, problems)
    end
  end
  missing_keys(hud, view.words or {}, "hud", problems)
end

local function check_hud(lore, problems)
  local hud = lore.hud
  if type(hud) ~= "table" then
    return
  end
  for _, key in ipairs(M.HUD_KEYS) do
    missing_keys((hud.keys or {})[key], M.HUD_KEY_FIELDS, "hud.keys." .. key, problems)
  end
  for _, kind in ipairs(M.HUD_KINDS) do
    missing_keys((hud.kinds or {})[kind], { "name" }, "hud.kinds." .. kind, problems)
  end
  missing_keys(hud.trophy_icons, M.HUD_TROPHY_ICONS, "hud.trophy_icons", problems)
  check_hud_view(hud, (lore.skin or {}).dashboard or "roundtable", problems)
end

local function check_palette(region, problems)
  local p = region.palette or {}
  for _, slot in ipairs(M.SLOTS) do
    if not (p[slot] or ""):match("^#%x%x%x%x%x%x$") then
      table.insert(problems, ("%s.palette.%s is not a #RRGGBB color"):format(region.name, slot))
      return false
    end
  end
  if p.yellow == p.red then
    table.insert(problems, region.name .. " uses its accent as the error color")
  end
  for slot, floor in pairs(themes.SLOT_FLOORS) do
    local ratio = themes.slot_contrast(p, slot)
    if ratio < floor then
      table.insert(
        problems,
        ("%s %s contrast %.2f, it needs %.1f to read"):format(region.name, slot, ratio, floor)
      )
    end
  end
  if themes.contrast(themes.derive(p).separator, p.base) < 2.0 then
    table.insert(problems, region.name .. " separators are too faint on its base")
  end
  local panel = themes.contrast(themes.derive(p).panel, p.base)
  if panel < 1.07 or panel >= 1.15 then
    table.insert(
      problems,
      ("%s panels contrast %.2f, keep it between 1.07 and 1.15"):format(region.name, panel)
    )
  end
  return true
end

-- a region's own night: it leans toward one of its own colors, names only real slots, and still
-- passes every palette and syntax check once the night has lit it
local function check_night(lore, region, problems)
  local night = region.night
  if night == nil then
    return
  end
  local p = region.palette
  if night.color and not (vim.tbl_contains(M.SLOTS, night.color) and p[night.color]) then
    table.insert(problems, ("%s.night.color names %s, no slot"):format(region.name, night.color))
    return
  end
  for slot, color in pairs(night.palette or {}) do
    if not vim.tbl_contains(M.SLOTS, slot) or not tostring(color):match("^#%x%x%x%x%x%x$") then
      table.insert(
        problems,
        ("%s.night.palette.%s is not a slot's color"):format(region.name, slot)
      )
      return
    end
  end
  if (night.palette or {}).yellow == p.red then
    table.insert(problems, region.name .. " uses its accent as the error color at night")
  end
  local lit = themes.daylight(region, themes.phase(0))
  lit.name = region.name .. " at night"
  if check_palette(lit, problems) then
    check_syntax(lore, lit, problems)
  end
end

-- every stage of a region's written lines answers every moment, and a stage of an arc its scenes
local function check_voices(lore, region, problems)
  local entry = (lore.voices or {})[region.name] or {}
  for _, stage in ipairs(require("yggdrasil.approval.actions").every_stage(entry)) do
    local where = region.name .. (stage.stage and " (" .. stage.stage .. ")" or "")
    for _, moment in ipairs(voice.MOMENTS) do
      if not voice.line({ [region.name] = stage.entry }, region.name, moment, 0, nil) then
        table.insert(problems, ("%s has no voice for %s"):format(where, moment))
      end
    end
  end
end

-- whether yggdrasil/voice can ever be asked to say a moment, so an arc never waits on a typo
local function known_moment(moment)
  return voice.written_moment(moment) or vim.tbl_contains(voice.SPOKEN, moment)
end

-- every moment an arc values or waits for is one the voice can witness
local function check_arc(lore, region, problems)
  local arc = ((lore.script or {})[region.name] or {}).arc
  if not arc then
    return
  end
  local moments = vim.list_extend(vim.tbl_keys(arc.deltas or {}), arc.turn_needs or {})
  for _, moment in ipairs(moments) do
    if not known_moment(moment) then
      table.insert(problems, ("%s arc counts %s, which no voice says"):format(region.name, moment))
    end
  end
end

local function check_region(lore, region, portrait_exists, problems)
  missing_keys(
    region,
    { "name", "title", "tagline", "character", "portrait", "palette" },
    "region",
    problems
  )
  if not region.name then
    return
  end
  unknown_choice((region.skin or {}).border, M.BORDERS, region.name .. ".skin.border", problems)
  local scenes = vim.tbl_keys(require("yggdrasil.opening.actions").SCENES)
  unknown_choice((region.skin or {}).scene, scenes, region.name .. ".skin.scene", problems)
  if not (lore.bosses or {})[region.name] then
    table.insert(problems, region.name .. " has no boss")
  end
  if not (lore.weather or {})[region.name] then
    table.insert(problems, region.name .. " has no weather")
  end
  check_voices(lore, region, problems)
  check_arc(lore, region, problems)
  if region.portrait and portrait_exists and not portrait_exists(region.portrait) then
    table.insert(
      problems,
      ("%s portrait %s is not in images/portraits"):format(region.name, region.portrait)
    )
  end
  if region.figure and portrait_exists and not portrait_exists(region.figure) then
    table.insert(
      problems,
      ("%s figure %s is not in images/portraits"):format(region.name, region.figure)
    )
  end
  if check_palette(region, problems) then
    check_syntax(lore, region, problems)
    check_night(lore, region, problems)
  end
end

local function check_feats(lore, problems)
  local named = (lore.trophies or {}).feats
  if type(named) ~= "table" then
    return
  end
  missing_keys(named, require("yggdrasil.feats.actions").ids(), "trophies.feats", problems)
end

local function check_quests(lore, problems)
  for name, keys in pairs(M.QUESTS) do
    missing_keys(lore[name], keys, name, problems)
  end
  check_feats(lore, problems)
  local enemies = (lore.bestiary or {}).enemies
  if enemies ~= nil and (type(enemies) ~= "table" or #enemies == 0) then
    table.insert(problems, "bestiary.enemies is empty")
  end
end

local function check_regions(lore, portrait_exists, problems)
  if type(lore.regions) ~= "table" or #lore.regions == 0 then
    table.insert(problems, "regions is empty")
    return
  end
  local accents = {}
  for _, region in ipairs(lore.regions) do
    check_region(lore, region, portrait_exists, problems)
    local accent = (region.palette or {}).yellow
    if accent and accents[accent] then
      table.insert(problems, ("%s shares its accent with %s"):format(region.name, accents[accent]))
    end
    if accent then
      accents[accent] = region.name
    end
  end
end

--- Lists everything a franchise is missing or gets wrong, empty when it is ready to play.
---@param lore table franchise lore
---@param portrait_exists? fun(file: string): boolean checks a portrait file, skipped when nil
---@return string[] problems
function M.problems(lore, portrait_exists)
  local problems = {}
  missing_keys(lore, { "name", "title", "currency", "claude", "music", "hud" }, "lore", problems)
  missing_keys(lore.banners, M.BANNERS, "banners", problems)
  missing_keys(lore.mechanics, M.MECHANICS, "mechanics", problems)
  missing_keys(lore.skin, M.SKIN, "skin", problems)
  missing_keys(lore, M.LISTS, "lore", problems)
  missing_keys(lore.coach, M.COACH, "coach", problems)
  check_choices(lore, problems)
  check_lines(lore, problems)
  check_words(lore, problems)
  check_music(lore, problems)
  check_chrome(lore, problems)
  check_claude(lore, problems)
  check_combat(lore, problems)
  check_signature(lore, problems)
  check_hud(lore, problems)
  check_quests(lore, problems)
  check_regions(lore, portrait_exists, problems)
  return problems
end

return M
