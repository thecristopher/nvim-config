-- Elizabeth: everything the config says and shows while she crosses the worlds of the tree with you. She is
-- the protagonist and she walks beside the programmer, every week in another world of the tree
-- (universes.lua), living there as one of its own: Shadowheart, Aelith or Magik today, and
-- the rest of the cast once their worlds open. Whoever she is, she signs as herself
-- (skin.signature): her monogram, her kiss and her name in lipstick.
return {
  name = "elizabeth",
  title = "Worlds of Yggdrasil",

  universes = require("yggdrasil.franchise.lore.elizabeth.universes"),
  regions = require("yggdrasil.franchise.lore.elizabeth.regions"),
  skin = require("yggdrasil.franchise.lore.elizabeth.skin"),
  listening = require("yggdrasil.franchise.lore.elizabeth.listening"),
  voices = require("yggdrasil.franchise.lore.elizabeth.voices"),
  -- the takes said out loud through Fish Audio, see lua/yggdrasil/voice/studio
  script = require("yggdrasil.franchise.lore.elizabeth.script"),
  -- the ladder's bosses who speak in their own voice (yggdrasil/ladder)
  foes = require("yggdrasil.franchise.lore.elizabeth.foes"),
  -- the bosses as a PR's finishing move shows them (yggdrasil/cinema/battle)
  figures = require("yggdrasil.franchise.lore.elizabeth.figures"),
  -- the answers Cris may give to an arc's scenes (yggdrasil/approval)
  choices = require("yggdrasil.franchise.lore.elizabeth.choices"),
  -- the 8 bit sprites each world pops on a save or a win, see lua/yggdrasil/pixel
  pixels = require("yggdrasil.franchise.lore.elizabeth.pixels"),
  lines = require("yggdrasil.franchise.lore.elizabeth.lines"),
  -- what the HUD calls its keys, tabs and items, see lua/yggdrasil/hud
  hud = require("yggdrasil.franchise.lore.elizabeth.hud"),

  -- which version of each mechanic plays, unless the world of the week brings its own (universes.lua)
  mechanics = {
    travel = "portal", -- rings of light close on one project and open on the next
    boss = "duel", -- the world's villain bars the road with a health bar
    rest = "world_tree", -- the repo's tree over the water, or a fire on a small screen
    ranking = true, -- every run on the road gets its rank
    summon = "sign", -- a golden sign rises and a companion joins the road
    context = "estus", -- what Claude has left are provisions, compacting fills them again
    aura = "breath", -- the panel's edge breathes in the world's own color
  },

  -- hearts, and what you drop when you die is a broken one waiting to be mended
  currency = { glyph = "󰋑", stain = "󰋔" },

  -- back-to-basics: the names the HUD gives the drills, the coach is Elizabeth as who she is in this world
  coach = {
    played_by = "Elizabeth",
    -- who she is in this world leads every line and exercise, now and then the wife slips out and covers it
    bond = "Elizabeth, the learner's wife, crossing the worlds of the tree beside him. In this one she lives as {character}: {character}'s personality, attitude and way of talking drive every line and set the tone of every exercise. She is a lady, warm and flirty in {character}'s way, with a pet name in {character}'s voice and a wink now and then. But she is crazy about him, and once in a while, not every time, something spicy slips out of her mid sentence (where she would like to take him tonight, what she would like to take off), she cuts herself off, clears her throat and covers it with a clumsy, innocent ending, then carries on as {character} as if nothing happened. Never graphic and never a remark about his body.",
    training = "Training",
    lessons = "Lessons",
    onsite = "The Proving",
    concepts = "Lore",
    hint = "A whisper from me for %d XP?",
    buy = "Tell me",
    leave = "I'll find the way",
  },

  -- Claude Code's statusline bars and spinner shared by every world, each region adds its own in
  -- regions.lua (yggdrasil/claude_ui writes the verbs of the region in use into settings)
  claude = {
    bars = { five_hour = "DAY", seven_day = "ROAD" },
    -- the panel's crown (yggdrasil/summon): an ally each, the footprints, the provisions
    glyphs = {
      crew = "󰀄",
      trail = "󰋚",
      context = "󰋑",
      meter = { full = "●", empty = "○" },
      modes = { default = "◈", plan = "󰍉", accept = "󰐊", bypass = "󰈸" },
    },
    verbs = {
      "Reading the stars",
      "Following the thread of light",
      "Climbing the tree",
      "Crossing between worlds",
      "Studying the map",
      "Keeping the fire going",
      "Scouting ahead",
    },
  },

  -- the now playing panel's title and what its lyrics say while they are not there
  music = {
    title = "Her Playlist",
    now_playing = "Song of the road",
    loading = "Humming the first notes…",
    missing = "No words for this one",
    instrumental = "Just the melody",
  },

  -- who bars the road in each region
  bosses = {
    westview = "Doctor Doom 2099",
    separate_ways = "Pesanta",
    shadowfell = "Ketheric Thorm",
    danger_room = "Mister Sinister",
    limbo = "Belasco",
    limgrave = "Margit",
    raccoon_city = "Nemesis",
    haligtree = "Radahn",
    shiranui = "Geese Howard",
    makai = "Jedah Dohma",
    dispatch = "Shroud",
  },

  -- the week's boss ladder of a region (yggdrasil/ladder): Monday's boss first and Friday's last,
  -- the weekend stays on the last. Shadowheart's walks her own story in Baldur's Gate 3, and
  -- Aelith's walks hers in the Lands Between, from the gate at Stormhill to the first Elden Lord
  ladders = {
    limbo = { "Limbo Imp", "Stepping Disc Warden", "S'ym", "N'astirh", "Belasco" },
    shadowfell = {
      "Auntie Ethel",
      "Dror Ragzlin",
      "Balthazar",
      "Ketheric Thorm",
      "Viconia DeVir",
    },
    limgrave = {
      "Margit",
      "Godrick the Grafted",
      "Rennala",
      "Radahn",
      "Godfrey",
    },
  },

  -- how a boss is written in full where the screen names it (`boss.titled`). The characters keep to
  -- the short name, nobody shouts a whole title
  titles = {
    ["Margit"] = "Margit, the Fell Omen",
    ["Rennala"] = "Rennala, Queen of the Full Moon",
    ["Radahn"] = "Starscourge Radahn",
    ["Godfrey"] = "Godfrey, First Elden Lord",
  },

  -- drift says where particles travel, speed is rows per second,
  -- from and to are the palette slots a particle glows between as it heats up
  weather = {
    -- chaos magic sparks rising through the golden hour
    westview = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 1.4, 3.6 },
      from = "peach",
      to = "yellow",
    },
    -- dust in a slanted sunbeam, barely moving
    separate_ways = {
      glyphs = { "·", "∙", "˙" },
      drift = "float",
      speed = { 0.2, 0.6 },
      from = "overlay2",
      to = "peach",
    },
    -- moonlight motes settling over the ruins
    shadowfell = {
      glyphs = { "·", "∘", "˙" },
      drift = "fall",
      speed = { 0.6, 1.6 },
      from = "overlay2",
      to = "yellow",
    },
    -- psychic sparks flicking off the blade, quick and bright
    danger_room = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 2.4, 5.2 },
      from = "lavender",
      to = "yellow",
    },
    -- embers off a stepping disc, rising out of Limbo
    limbo = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 1.8, 4.2 },
      from = "peach",
      to = "yellow",
    },
    -- grace motes floating over the first site of grace
    limgrave = {
      glyphs = { "·", "∙", "˙" },
      drift = "float",
      speed = { 0.3, 0.8 },
      from = "green",
      to = "yellow",
    },
    -- ash falling over the burning city
    raccoon_city = {
      glyphs = { "·", "˙", "∙" },
      drift = "fall",
      speed = { 0.8, 2.0 },
      from = "overlay2",
      to = "peach",
    },
    -- scarlet rot drifting down from the tree
    haligtree = {
      glyphs = { "·", "∙", "•" },
      drift = "fall",
      speed = { 0.6, 1.6 },
      from = "red",
      to = "yellow",
    },
    -- sparks off the fan of fire
    shiranui = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 2.0, 4.6 },
      from = "red",
      to = "yellow",
    },
    -- moonlit motes drifting over the castle, slow like a bored night
    makai = {
      glyphs = { "·", "∘", "˙" },
      drift = "float",
      speed = { 0.4, 1.0 },
      from = "mauve",
      to = "yellow",
    },
    -- hellfire sparks off the sword, rising fast
    dispatch = {
      glyphs = { "·", "∙", "•" },
      drift = "rise",
      speed = { 2.2, 4.8 },
      from = "red",
      to = "yellow",
    },
  },

  -- the CI run of the branch, in the statusline
  ci = { running = "On the road", passed = "Safe passage", failed = "Ambushed" },

  -- review threads still open on the branch's PR, left on their lines
  threads = {
    title = "Voices on the Road",
    resolved = "Answered",
    none = "No voices on this PR",
    no_pr = "No gate open yet, this branch has no PR",
  },

  -- who guards a merge conflict, and how many conflicted files the repo still holds
  conflict = { boss = "The Tangled Timeline", left = "%d files split between worlds" },

  -- every kind of error you cleared becomes a foe you put down together
  bestiary = {
    title = "Bestiary",
    empty = "Nothing felled yet",
    enemies = require("yggdrasil.franchise.universe").enemies(
      require("yggdrasil.franchise.lore.elizabeth.universes")
    ),
  },

  -- a focus block: the worlds go quiet and the block gets its own rank
  expedition = {
    name = "Expedition",
    started = "We set out, %d minutes of road",
    ended = "Back at camp",
  },

  -- the days you worked, as a grid
  -- the year card (:Wrapped) names its year with year
  chronicle = { title = "Travel Log", year = "The Road of %d" },

  -- the HUD's trophies: foes felled from the bestiary, the best rank, the days fought and the
  -- longest streak of days in a row, from the chronicle
  trophies = {
    title = "Keepsakes",
    felled = "Foes felled",
    rank = "Best rank",
    days = "Days on the road",
    streak = "Longest stretch",
    empty = "No keepsakes yet, the road just began",
    -- the toast over an unlocked feat, how a cycle past the first is named, and every feat
    unlocked = "Keepsake found",
    cycle = "Journey %d",
    feats = {
      first_blood = "First Foe",
      hundred_foes = "Hundred Felled",
      thousand_foes = "Legend of Every World",
      first_s = "Flawless Crossing",
      ten_s = "Master of the Road",
      week_streak = "Seven Suns",
      month_streak = "A Full Moon Together",
      hundred_days = "Hundred Days Together",
      marathon = "The Long March",
      hundred_saves = "Hundred Campfires",
      night_shift = "Under Strange Stars",
      new_cycle = "Once More Around the Tree",
    },
  },

  -- each world lays its own over these (banner/actions/profiles.lua)
  banners = {
    felled = "FOE DEFEATED",
    great = "WORLD SAVED",
    died = "FALLEN",
    grace = "WAYPOINT FOUND",
    cleansed = "CURSE LIFTED",
  },

  -- what she says on the HUD in a region without its own lines, each one in regions.lua brings its
  -- own so it only ever speaks of its own world
  hub_messages = {
    "So many worlds, and you still debug in every one",
    "Stay close, the light closes fast",
    "The tree remembers every commit",
    "Rest first, then the next world",
    "I already knew the bug was there",
  },

  -- the blanks she fills when she leaves a note on a line
  message_templates = {
    "Note: %s",
    "Watch out for %s",
    "%s needs another look",
    "Leave %s behind",
    "Don't trust %s",
    "%s ahead",
    "Try another way around %s",
    "Be brave, %s",
    "I left %s for you",
    "Something about %s feels wrong…",
  },

  -- folders every project has get the place that fits them best
  landmarks = {
    tests = "Proving Grounds",
    test = "Proving Grounds",
    spec = "Proving Grounds",
    __tests__ = "Proving Grounds",
    docs = "Library of Worlds",
    scripts = "Workshop",
    node_modules = "Endless Vault",
    vendor = "Endless Vault",
    [".github"] = "Watchtower",
    assets = "Treasury",
    images = "Gallery",
    config = "The Roots",
    lib = "Beneath the Roots",
    components = "Armory",
    api = "The Gate",
  },

  -- the tree between the worlds, shared by all of them; each region in regions.lua brings its own
  places = {
    "The World Tree",
    "The Space Between",
    "The Still Water",
  },

  -- what the thing under the cursor would be in the satchel, most specific capture first
  item_categories = {
    { "function.method", "Spell" },
    { "function", "Art" },
    { "constructor", "Forge" },
    { "type", "Lineage" },
    { "variable.parameter", "Reagent" },
    { "variable.member", "Charm" },
    { "property", "Charm" },
    { "constant", "Heirloom" },
    { "boolean", "Heirloom" },
    { "number", "Heirloom" },
    { "module", "World" },
    { "keyword", "Rune" },
    { "string", "Inscription" },
    { "variable", "Item" },
  },

  -- what the editor's chrome says: mode names in the statusline, command line titles, the picker's
  -- preview and the notification titles per level
  chrome = {
    modes = {
      normal = "WANDER",
      insert = "WRITE",
      visual = "AIM",
      replace = "REFORGE",
      command = "COMMAND",
      terminal = "PORTAL",
    },
    cmdline = "Command",
    search = "Seek",
    examine = "Examine",
    history = "Travel Log",
    -- the explorer's title over the tree
    tree = "World Tree",
    notify = {
      info = "Word",
      warn = "Careful",
      error = "Danger",
      debug = "Note",
      trace = "Trail",
    },
  },

  words = {
    traveler = "Traveler",
    hub = "Camp",
    sites = "Waypoints",
    site = "Waypoint",
    sites_found = "waypoints found",
    no_sites = "No waypoints yet. Scouting the land…",
    rise = "press any key, the road goes on",
    choose_region = "Choose World",
    region_prompt = "Which world do we cross to?",
    phantom = "Traces left by %s",
    past_self = "Your own footprints",
    salute = "Elizabeth raises a hand to you across the light",
    motion_on = "The worlds turn again",
    motion_off = "The worlds hold still",
    map = "World Map",
    arts = "Arts",
    -- what a travel by door says while it loads
    loading = "Crossing over…",
    -- carved over the water while they rest under the tree, and the line under it
    resting = "Rest",
    back_soon = "The road waits for us",
    -- the menu by the fire, on a screen too small for the tree
    grace_menu = { "Rest a while", "Look at the map", "Talk to her", "Set out" },
    last_run = "Last run",
    -- the results line: the run's rank, its saves and the lines it fixed
    rank = "Rank",
    saves = "saves",
    fixes = "fixes",
  },
}
