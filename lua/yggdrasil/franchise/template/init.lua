-- __title__: everything the config says and shows while it lives in this world.
-- Made by :Franchise new. Fill every list, then run :checkhealth yggdrasil to see what is left.
return {
  name = "__name__",
  title = "__title__",

  regions = require("yggdrasil.franchise.lore.__name__.regions"),
  skin = require("yggdrasil.franchise.lore.__name__.skin"),
  voices = require("yggdrasil.franchise.lore.__name__.voices"),
  -- the takes said out loud through Fish Audio, see lua/yggdrasil/voice/studio
  script = require("yggdrasil.franchise.lore.__name__.script"),
  lines = require("yggdrasil.franchise.lore.__name__.lines"),
  -- what the HUD calls its keys, tabs and items, see lua/yggdrasil/hud
  hud = require("yggdrasil.franchise.lore.__name__.hud"),

  -- which version of each mechanic this world plays
  mechanics = {
    travel = "fog", -- "fog", "door", "curtain" or "shutter"
    boss = "duel", -- "duel" (health bar), "stalker" (walks toward you) or "scene" (hearts to mend)
    status = "grace", -- "grace" (breathing glyph), "ecg" (Fine, Caution, Danger), "heartbeat" or "lightmeter"
    rest = "embers", -- "embers", "typewriter" or "golden_hour"
    ranking = false, -- true shows the last run's rank on the hub
    summon = "sign", -- "sign", "radio" or "clapper": how Claude's panel opens
    context = "estus", -- "estus", "typewriter" or "reel": what Claude has left and how it compacts
    aura = "breath", -- "breath", "ecg" or "stage_lights": how the panel shows what Claude does
  },

  currency = { glyph = "◈", stain = "󰈸" },

  -- back-to-basics: the names the HUD gives the drills, the coach is the region's character.
  -- played_by and bond (with {character}) make the coach someone playing the role, bound to you
  coach = {
    training = "Training",
    lessons = "Lessons",
    onsite = "Onsite",
    concepts = "Concepts",
    hint = "Buy a hint for %d XP?",
    buy = "Buy",
    leave = "Leave",
  },

  -- Claude Code's statusline: the 5 hour limit and the weekly one, plus spinner verbs
  claude = {
    bars = { five_hour = "MP", seven_day = "ST" },
    -- the panel's crown (yggdrasil/summon): one per helper, the trail, the context and its meter
    glyphs = {
      crew = "󰊠",
      trail = "󱙝",
      context = "󰂓",
      meter = { full = "◆", empty = "◇" },
      modes = { default = "󰓥", plan = "󰯂", accept = "󰁨", bypass = "󰈸" },
    },
    verbs = { "Exploring __title__" },
  },

  -- the now playing panel's title and what its lyrics say while they are not there
  music = {
    title = "Now playing",
    now_playing = "Now playing",
    loading = "Looking for the lyrics…",
    missing = "No lyrics for this one",
    instrumental = "Instrumental",
  },

  -- who guards each region, one per region name
  bosses = {
    first_region = "The First Boss",
  },

  -- one per region name: glyphs, drift (rise, fall or float), speed in rows per second, palette slots
  weather = {
    first_region = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 1.6, 4.0 },
      from = "peach",
      to = "yellow",
    },
  },

  -- the CI run of the branch, in the statusline
  ci = { running = "CI running", passed = "CI passed", failed = "CI failed" },

  -- review threads still open on the branch's PR
  threads = {
    title = "Review threads",
    resolved = "Thread resolved",
    none = "No open threads on this PR",
    -- when the branch has no PR at all
    no_pr = "This branch has no PR yet",
  },

  -- who guards a merge conflict, and how many conflicted files are left
  conflict = { boss = "The Merge", left = "%d files left" },

  -- every kind of error cleared becomes a foe, picked from enemies by its code
  bestiary = { title = "Bestiary", empty = "Nothing felled yet", enemies = { "The First Foe" } },

  -- a focus block with its own rank
  expedition = { name = "Focus", started = "Focus for %d minutes", ended = "Focus over" },

  -- the year card (:Wrapped) names its year with year
  chronicle = { title = "Chronicle", year = "Your %d" },

  -- the HUD's trophies: foes felled from the bestiary, the best rank, the days fought and the
  -- longest streak of days in a row, from the chronicle
  trophies = {
    title = "Trophies",
    felled = "Enemies defeated",
    rank = "Best rank",
    days = "Days played",
    streak = "Longest streak",
    empty = "No trophies yet",
    -- the toast over an unlocked feat, how a cycle past the first is named, and every feat
    unlocked = "Trophy unlocked",
    cycle = "Cycle %d",
    feats = {
      first_blood = "First Blood",
      hundred_foes = "Hundred Foes",
      thousand_foes = "Thousand Foes",
      first_s = "First S Rank",
      ten_s = "Ten S Ranks",
      week_streak = "Week Streak",
      month_streak = "Month Streak",
      hundred_days = "Hundred Days",
      marathon = "Marathon",
      hundred_saves = "Hundred Saves",
      night_shift = "Night Shift",
      new_cycle = "New Cycle",
    },
  },

  banners = {
    felled = "ENEMY FELLED",
    great = "GREAT ENEMY FELLED",
    died = "YOU DIED",
    grace = "CHECKPOINT REACHED",
    cleansed = "AREA CLEARED",
  },

  hub_messages = {
    "Write the first message of __title__ here",
  },

  message_templates = {
    "Try %s",
    "Be wary of %s",
  },

  landmarks = {
    tests = "The Proving Grounds",
  },

  places = {
    "The First Place",
  },

  item_categories = {
    { "function", "Skill" },
    { "type", "Relic" },
    { "string", "Note" },
    { "variable", "Item" },
  },

  -- what the editor's chrome says: mode names in the statusline, command line titles, the picker's
  -- preview and the notification titles per level
  chrome = {
    modes = {
      normal = "NORMAL",
      insert = "INSERT",
      visual = "VISUAL",
      replace = "REPLACE",
      command = "COMMAND",
      terminal = "TERMINAL",
    },
    cmdline = "Command",
    search = "Search",
    examine = "Preview",
    -- the title of the notification history
    history = "Notification History",
    -- the explorer's title over the tree
    tree = "Explorer",
    notify = { info = "Info", warn = "Warning", error = "Error", debug = "Debug", trace = "Trace" },
  },

  words = {
    traveler = "Traveler",
    hub = "Hub",
    sites = "Checkpoints",
    site = "Checkpoint",
    sites_found = "checkpoints found",
    no_sites = "No checkpoints yet. Scanning…",
    rise = "press any key to continue",
    choose_region = "Choose Region",
    region_prompt = "Choose your region",
    phantom = "Echo of %s",
    past_self = "Your past self",
    salute = "__title__ salutes you",
    motion_on = "The world moves again",
    motion_off = "The world stands still",
    map = "Map",
    arts = "Commands",
    -- the menu that waits while you rest (rest = "embers")
    grace_menu = { "Pass time", "Level up", "Sort items" },
  },
}
