-- Resident Evil: everything the config says and shows while it survives Raccoon City.
return {
  name = "resident_evil",
  title = "Resident Evil",

  regions = require("yggdrasil.franchise.lore.resident_evil.regions"),
  skin = require("yggdrasil.franchise.lore.resident_evil.skin"),
  voices = require("yggdrasil.franchise.lore.resident_evil.voices"),
  -- the takes said out loud through Fish Audio, see lua/yggdrasil/voice/studio
  script = require("yggdrasil.franchise.lore.resident_evil.script"),
  -- the 8 bit sprites each region pops on a save or a win, see lua/yggdrasil/pixel
  pixels = require("yggdrasil.franchise.lore.resident_evil.pixels"),
  lines = require("yggdrasil.franchise.lore.resident_evil.lines"),
  -- what the HUD calls its keys, tabs and items, see lua/yggdrasil/hud
  hud = require("yggdrasil.franchise.lore.resident_evil.hud"),

  -- which version of each mechanic this world plays
  mechanics = {
    travel = "door", -- the screen goes dark and a door creaks open
    boss = "stalker", -- the boss hunts you instead of standing still
    status = "ecg", -- the health ECG: Fine, Caution, Danger
    rest = "typewriter", -- the safe room typewriter writes your save
    ranking = true, -- the results screen ranks the last run
    summon = "radio", -- Claude comes in over the radio, static first
    context = "typewriter", -- what Claude has left is a page, compacting spends an ink ribbon
    aura = "ecg", -- the panel reads Fine, Caution or Danger by what Claude is doing
  },

  -- pesetas, and what you drop when you die is still yours to reclaim
  currency = { glyph = "₧", stain = "󰂧" },

  -- back-to-basics: what the HUD calls the daily drills, the coach is the region's character
  coach = {
    training = "Training Room",
    lessons = "Lesson Files",
    -- the final level of a path, staged as a boss fight
    onsite = "Final Exam",
    -- the concepts fought so far, as a map of rooms
    concepts = "Upgrades",
    -- what is asked before a hint is bought, the price in XP fills the blank
    hint = "What are ya buyin'? A hint for %d XP",
    buy = "Buy",
    leave = "Leave",
  },

  -- Claude Code's statusline bars and spinner (claude/install.lua merges the verbs into settings)
  claude = {
    bars = { five_hour = "AMMO", seven_day = "HERBS" },
    -- the panel's crown (yggdrasil/summon): backup per helper, footprints, the typewriter's page
    glyphs = {
      crew = "󰀎",
      trail = "󰽒",
      context = "󰼭",
      meter = { full = "▮", empty = "▯" },
      modes = { default = "󰐺", plan = "󰍎", accept = "󰌆", bypass = "󰈸" },
    },
    verbs = {
      "Checking the map",
      "Combining herbs",
      "Saving at the typewriter",
      "Solving the crest puzzle",
      "Reloading",
      "Talking to the merchant",
      "Opening the door slowly",
      "Sorting the item box",
      "Outrunning Nemesis",
      "Reading a file",
    },
  },

  -- the now playing panel's title and what its lyrics say while they are not there
  music = {
    title = "Save Room",
    now_playing = "Tape obtained",
    loading = "Searching the files…",
    missing = "No file on this song",
    instrumental = "Instrumental tape",
  },

  -- the merchant shows up every time your pesetas cross another MERCHANT_EVERY
  merchant = {
    "What are ya buyin'?",
    "Got a selection of good things on sale, stranger!",
    "Ahh, I'll buy it at a high price!",
    "Heh heh heh, thank you!",
    "Is that all, stranger?",
  },

  -- how a banner kind moves in this world, merged over its defaults
  banner_styles = {
    -- no band: the whole screen slowly sinks to black and the words bleed out of it
    died = {
      look = "blackout",
      drip = true,
      band = 1,
      stagger = 0,
      letter_ms = 900,
      fade_in = 1500,
      fade_out = 1400,
      duration = 5600,
    },
  },

  -- who stalks each location when errors pile up
  bosses = {
    raccoon_city = "Nemesis T-Type",
    rpd = "Mr. X, Tyrant T-00",
    the_island = "Osmund Saddler",
  },

  -- drift says where particles travel, speed is rows per second,
  -- from and to are the palette slots a particle glows between as it heats up
  weather = {
    raccoon_city = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 2.5, 5.5 },
      from = "yellow",
      to = "peach",
    },
    rpd = {
      glyphs = { "·", "╎", "│" },
      drift = "fall",
      speed = { 9.0, 15.0 },
      from = "overlay2",
      to = "sky",
    },
    the_island = {
      glyphs = { "·", "∙", "˙" },
      drift = "float",
      speed = { 0.4, 1.2 },
      from = "overlay2",
      to = "yellow",
    },
  },

  -- the CI run of the branch, in the statusline
  ci = { running = "Radio static", passed = "All clear", failed = "Mayday" },

  -- review threads still open on the branch's PR, left on their lines
  threads = {
    title = "Radio Transmissions",
    resolved = "Transmission answered",
    none = "No open transmissions on this PR",
    no_pr = "No channel open, this branch has no PR yet",
  },

  -- who guards a merge conflict, and how many conflicted files the repo still holds
  conflict = { boss = "Uroboros", left = "%d files infected" },

  -- every kind of error you cleared becomes a creature you neutralized
  bestiary = {
    title = "Enemy Files",
    empty = "No B.O.W.s neutralized here yet",
    enemies = {
      "Zombie",
      "Cerberus",
      "Licker",
      "Hunter",
      "Crimson Head",
      "Ganado",
      "Regenerador",
      "Plaga Parasite",
      "Majini",
      "Molded",
      "Lycan",
      "Chimera",
      "Drain Deimos",
      "Iron Maiden",
      "Garrador",
      "Novistador",
    },
  },

  -- a focus block: the world goes quiet and the block gets its own rank
  expedition = {
    name = "Mission",
    started = "Mission start, %d minutes on the clock",
    ended = "Mission over",
  },

  -- the days you fought, as a grid
  -- the year card (:Wrapped) names its year with year
  chronicle = { title = "Mission Log", year = "Mission Report %d" },

  -- the HUD's trophies: foes felled from the bestiary, the best rank, the days fought and the
  -- longest streak of days in a row, from the chronicle
  trophies = {
    title = "Records",
    felled = "Enemies killed",
    rank = "Best rank",
    days = "Days survived",
    streak = "Longest streak",
    empty = "No records yet",
    -- the toast over an unlocked feat, how a cycle past the first is named, and every feat
    unlocked = "Trophy unlocked",
    cycle = "New Game Plus %d",
    feats = {
      first_blood = "First Kill",
      hundred_foes = "Hundred Infected",
      thousand_foes = "Outbreak Contained",
      first_s = "S Rank Survivor",
      ten_s = "Infinite Rocket Launcher",
      week_streak = "Seven Days in Raccoon City",
      month_streak = "Survived the Month",
      hundred_days = "Veteran Agent",
      marathon = "No Save Room in Sight",
      hundred_saves = "Ink Ribbon Hoarder",
      night_shift = "Night Shift at the RPD",
      new_cycle = "New Game Plus",
    },
  },

  banners = {
    felled = "THREAT NEUTRALIZED",
    great = "MISSION COMPLETE",
    died = "YOU ARE DEAD",
    grace = "SAFE ROOM FOUND",
    cleansed = "T-VIRUS CONTAINED",
  },

  hub_messages = {
    "Itchy. Tasty. Undefined.",
    "What are ya buyin'? A refactor?",
    "Stranger, stranger, now that's a stack trace",
    "You were almost a merge conflict sandwich!",
    "Don't open that door: legacy code",
    "Save often, ink ribbons are scarce",
    "Herbs don't heal off by one errors",
    "Your inventory is full of TODOs",
    "Combine a green and a red test for full health",
    "The T-Virus reached production...",
    "Where's everyone going? Bingo? No, standup",
    "Hunnigan, I need a code review",
    "Stay away from that Friday deploy",
    "Buy low, refactor high, thank you",
    "Something is moving in the logs...",
    "The lights are back on: tests pass",
  },

  -- the blanks survivors fill when they leave a note on a line
  message_templates = {
    "Note: %s",
    "Watch out for %s",
    "%s in the next room",
    "Save before %s",
    "Don't trust %s",
    "%s needs a key",
    "Combine %s with care",
    "Itchy, tasty %s",
    "Something about %s feels wrong...",
    "Ammo running low, %s",
  },

  -- folders every project has get the place that fits them best
  landmarks = {
    tests = "Umbrella Testing Facility",
    test = "Umbrella Testing Facility",
    spec = "Umbrella Testing Facility",
    __tests__ = "Umbrella Testing Facility",
    docs = "RPD Library",
    scripts = "Safe Room",
    node_modules = "Raccoon City Sewers",
    vendor = "Raccoon City Sewers",
    [".github"] = "S.T.A.R.S. Office",
    assets = "Art Gallery",
    images = "Art Gallery",
    config = "Main Hall",
    lib = "Umbrella Headquarters",
    components = "Clock Tower",
    api = "Communications Room",
  },

  places = {
    "Raccoon Police Department",
    "Spencer Mansion",
    "Arklay Laboratory",
    "Guardhouse",
    "St. Michael Clock Tower",
    "Raccoon Park",
    "Dead Factory",
    "NEST",
    "Raccoon General Hospital",
    "Kendo Gun Shop",
    "Orphanage",
    "Water Treatment Plant",
    "Rockfort Island",
    "Antarctic Base",
    "Salazar Castle",
    "The Village",
    "The Island",
    "Kijuju",
    "Baker House",
    "Castle Dimitrescu",
    "House Beneviento",
    "Moreau's Reservoir",
    "Heisenberg's Factory",
    "Raccoon City Sewers",
    "Umbrella Training Facility",
    "Ashford Mansion",
    "Queen Zenobia",
    "Tall Oaks",
  },

  -- what the thing under the cursor would be in your attaché case, most specific capture first
  item_categories = {
    { "function.method", "Custom Part" },
    { "function", "Weapon" },
    { "constructor", "Crafting Recipe" },
    { "type", "File" },
    { "variable.parameter", "Ammo" },
    { "variable.member", "Key Item" },
    { "property", "Key Item" },
    { "constant", "Treasure" },
    { "boolean", "Treasure" },
    { "number", "Treasure" },
    { "module", "Map" },
    { "keyword", "Ink Ribbon" },
    { "string", "Memo" },
    { "variable", "Item" },
  },

  -- what the editor's chrome says: mode names in the statusline, command line titles, the picker's
  -- preview and the notification titles per level
  chrome = {
    modes = {
      normal = "SURVIVE",
      insert = "TYPE",
      visual = "AIM",
      replace = "RELOAD",
      command = "RADIO",
      terminal = "PC",
    },
    cmdline = "Typewriter",
    search = "Search",
    examine = "Examine",
    history = "Radio Log",
    -- the explorer's title over the tree
    tree = "Map",
    notify = {
      info = "Radio",
      warn = "Caution",
      error = "Danger",
      debug = "Memo",
      trace = "Log",
    },
  },

  words = {
    traveler = "Survivor",
    hub = "Safe Room",
    sites = "Safe Rooms",
    site = "Safe Room",
    sites_found = "safe rooms found",
    no_sites = "No safe rooms yet. Searching the city…",
    rise = "press any key to leave the safe room",
    choose_region = "Choose Location",
    region_prompt = "Choose your location",
    phantom = "Files left by %s",
    past_self = "Your own diary entry",
    salute = "S.T.A.R.S. salutes you",
    motion_on = "Raccoon City wakes up",
    motion_off = "Time stops in the safe room",
    map = "Map",
    arts = "Commands",
    ink_ribbons = "Ink Ribbons",
    typewriter = "Will you use an Ink Ribbon?",
    -- small at the bottom of the screen while the door opens
    loading = "Now Loading",
    last_run = "Last run",
    -- the results line: the rank, the saves and the errors fixed
    rank = "Rank",
    saves = "saves",
    fixes = "fixes",
  },
}
