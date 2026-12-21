-- Elizabeth: everything the config says and shows while she plays her roles. Each region is a
-- stage and a costume (the Scarlet Witch, Ada, Shadowheart, Psylocke, Magik, Triss, Jill,
-- Malenia, Raven, Mai, Morrigan and Malevola), and the world is her photo shoot: the camera's shutter
-- between sets, a light meter for a status and the afternoon sun to rest in. Under every costume she
-- signs as herself (skin.signature): her monogram, her kiss and her name in lipstick.
return {
  name = "elizabeth",
  title = "Elizabeth",
  -- only played where vim.g.yggdrasil_opt_in names her, see lua/yggdrasil/options.lua
  opt_in = true,

  universes = require("yggdrasil.franchise.lore.elizabeth.universes"),
  regions = require("yggdrasil.franchise.lore.elizabeth.regions"),
  skin = require("yggdrasil.franchise.lore.elizabeth.skin"),
  voices = require("yggdrasil.franchise.lore.elizabeth.voices"),
  -- the takes said out loud through Fish Audio, see lua/yggdrasil/voice/studio
  script = require("yggdrasil.franchise.lore.elizabeth.script"),
  -- the ladder's bosses who speak in their own voice (yggdrasil/ladder)
  foes = require("yggdrasil.franchise.lore.elizabeth.foes"),
  -- the answers Cris may give to an arc's scenes (yggdrasil/approval)
  choices = require("yggdrasil.franchise.lore.elizabeth.choices"),
  -- the 8 bit sprites each role pops on a save or a win, see lua/yggdrasil/pixel
  pixels = require("yggdrasil.franchise.lore.elizabeth.pixels"),
  lines = require("yggdrasil.franchise.lore.elizabeth.lines"),
  -- what the HUD calls its keys, tabs and items, see lua/yggdrasil/hud
  hud = require("yggdrasil.franchise.lore.elizabeth.hud"),

  -- which version of each mechanic this world plays
  mechanics = {
    travel = "shutter", -- the iris closes on one set and opens on the next with the flash
    boss = "scene", -- the villain steals the scene, every hit mends one of her broken hearts
    status = "lightmeter", -- the exposure needle, on zero when clean and blown by the errors
    rest = "golden_hour", -- the afternoon sun through the blinds, like in her photos
    ranking = true, -- every run is a take, and every take gets its review
    summon = "clapper", -- the clapperboard snaps and the spotlight finds Claude
    context = "reel", -- what Claude has left is film on the reel, compacting changes it
    aura = "stage_lights", -- warm lights while Claude works, the red tally while it rolls
  },

  -- hearts, and what you drop when you die is a broken one waiting to be mended
  currency = { glyph = "󰋑", stain = "󰋔" },

  -- back-to-basics: the names the HUD gives the drills, the coach is Elizabeth in the region's role
  coach = {
    played_by = "Elizabeth",
    -- the role leads every line and every exercise, now and then the wife slips out and covers it
    bond = "Elizabeth, the learner's wife, cosplaying {character} for him. She commits to the role: {character}'s personality, attitude and way of talking drive every line and set the tone of every exercise. She is a lady, warm and flirty in {character}'s way, with a pet name in {character}'s voice and a wink now and then. But she is crazy about him, and once in a while, not every time, something spicy slips out of her mid sentence (where she would like to take him tonight, what she would like to take off), she cuts herself off, clears her throat and covers it with a clumsy, innocent ending, then carries on in the role as if nothing happened. Never graphic and never a remark about his body.",
    training = "Rehearsal",
    lessons = "Scripts",
    onsite = "Opening Night",
    concepts = "Wardrobe",
    hint = "A cue from the wings for %d XP?",
    buy = "Take it",
    leave = "I know my lines",
  },

  -- Claude Code's statusline bars and spinner shared by every role, each role adds its own in
  -- regions.lua (yggdrasil/claude_ui writes the verbs of the role in use into settings)
  claude = {
    bars = { five_hour = "TAKE", seven_day = "RUN" },
    -- the panel's crown (yggdrasil/summon): the masks per extra, spotlight marks, the reel
    glyphs = {
      crew = "󰴂",
      trail = "󰓈",
      context = "󰟞",
      meter = { full = "●", empty = "○" },
      modes = { default = "󰿎", plan = "󰯁", accept = "󰐊", bypass = "󰑊" },
    },
    verbs = {
      "Metering the light",
      "Finding the light",
      "Fixing the wig",
      "Lacing the boots",
      "Changing the lens",
      "Hitting the mark",
      "Focusing the shot",
    },
  },

  -- the now playing panel's title and what its lyrics say while they are not there
  music = {
    title = "Her Playlist",
    now_playing = "Now on stage",
    loading = "Humming the first notes…",
    missing = "No words for this one",
    instrumental = "Just the melody",
  },

  -- who stands against each stage when errors pile up
  bosses = {
    westview = "Doctor Doom 2099",
    separate_ways = "Pesanta",
    moonrise_towers = "Ketheric Thorm",
    danger_room = "Mister Sinister",
    limbo = "Belasco",
    limgrave = "Margit",
    raccoon_city = "Nemesis",
    haligtree = "Radahn",
    azarath = "Trigon",
    shiranui = "Geese Howard",
    makai = "Jedah Dohma",
    dispatch = "Shroud",
  },

  -- the week's boss ladder of a stage (yggdrasil/ladder): Monday's boss first and Friday's last,
  -- the weekend stays on the last. Shadowheart's walks her own story in Baldur's Gate 3, and
  -- Triss's walks hers in the Lands Between, up to the Fingers' own man at the Roundtable
  ladders = {
    limbo = { "Limbo Imp", "Stepping Disc Warden", "S'ym", "N'astirh", "Belasco" },
    moonrise_towers = {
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
      "Morgott",
      "Gideon Ofnir",
    },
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
    -- moonlight motes settling over the towers
    moonrise_towers = {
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
      from = "peach",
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
    -- soul self sparks rising from her cloak
    azarath = {
      glyphs = { "·", "∘", "˙" },
      drift = "rise",
      speed = { 0.8, 2.0 },
      from = "lavender",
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
  ci = { running = "Rolling", passed = "That's a wrap", failed = "Cut" },

  -- review threads still open on the branch's PR, left on their lines
  threads = {
    title = "Director's Notes",
    resolved = "Note taken",
    none = "No notes on this PR",
    no_pr = "No premiere yet, this branch has no PR",
  },

  -- who guards a merge conflict, and how many conflicted files the repo still holds
  conflict = { boss = "The Understudy", left = "%d scenes rewritten twice" },

  -- every kind of error you cleared becomes a villain she put down
  bestiary = {
    title = "Villains",
    empty = "No villains down yet",
    enemies = {
      "Hex Wraith",
      "Chaos Echo",
      "Sitcom Phantom",
      "Ganado",
      "Plaga",
      "Regenerador",
      "Shadow Cursed",
      "Intellect Devourer",
      "Mind Flayer",
      "Gnoll",
      "Absolute Cultist",
      "Shar's Shade",
      "Sentinel",
      "Marauder",
      "Wardrobe Moth",
      "Torn Seam",
      "Lost Prop",
      "Stage Fright",
      "Metroid",
      "Space Pirate",
      "Demon of Limbo",
      "Wrecking Crew",
      "Godrick Soldier",
      "Licker",
      "Zombie Dog",
      "Kindred of Rot",
      "Parademon",
      "Shadow Demon",
      "Fatal Fury",
    },
  },

  -- a focus block: the set goes quiet and the block gets its own rank
  expedition = {
    name = "Shoot",
    started = "Shooting, %d minutes on the clock",
    ended = "That's the shot",
  },

  -- the days you worked, as a grid
  -- the year card (:Wrapped) names its year with year
  chronicle = { title = "Call Sheet", year = "The %d Season" },

  -- the HUD's trophies: foes felled from the bestiary, the best rank, the days fought and the
  -- longest streak of days in a row, from the chronicle
  trophies = {
    title = "Awards",
    felled = "Villains upstaged",
    rank = "Best review",
    days = "Show days",
    streak = "Longest run",
    empty = "No awards yet, the season just began",
    -- the toast over an unlocked feat, how a cycle past the first is named, and every feat
    unlocked = "Award won",
    cycle = "Encore %d",
    feats = {
      first_blood = "Opening Night",
      hundred_foes = "Hundred Curtain Calls",
      thousand_foes = "Standing Ovation",
      first_s = "Rave Review",
      ten_s = "Critics' Darling",
      week_streak = "Sold Out Week",
      month_streak = "Season Run",
      hundred_days = "Hundred Shows",
      marathon = "Double Feature",
      hundred_saves = "Hundred Takes",
      night_shift = "Midnight Premiere",
      new_cycle = "The Encore",
    },
  },

  banners = {
    felled = "VILLAIN DEFEATED",
    great = "STANDING OVATION",
    died = "CUT!",
    grace = "NEW SET FOUND",
    cleansed = "HEX BROKEN",
  },

  -- CUT! comes with the film slate: its stick is raised over the words and snaps shut on them
  banner_styles = {
    died = { look = "clapper", stagger = 0, letter_ms = 300, fade_in = 250, duration = 3400 },
  },

  -- what the mirror says for a role without its own lines, each role in regions.lua brings its
  -- own so it only ever speaks of its own character
  hub_messages = {
    "Fix the wig, then fix the build",
    "This scene needs another take",
    "Lights, camera, refactor",
    "Save the scene before the next costume change",
    "She already knew the bug was there",
  },

  -- the blanks she fills when she leaves a note on a line
  message_templates = {
    "Note: %s",
    "Watch out for %s",
    "%s needs another take",
    "Cut %s from the scene",
    "Don't trust %s",
    "%s, but with more style",
    "Rewrite %s, the script allows it",
    "Break a leg, %s",
    "I left %s for you",
    "Something about %s feels wrong…",
  },

  -- folders every project has get the place that fits them best
  landmarks = {
    tests = "Rehearsal Room",
    test = "Rehearsal Room",
    spec = "Rehearsal Room",
    __tests__ = "Rehearsal Room",
    docs = "Script Library",
    scripts = "Prop Table",
    node_modules = "Prop Warehouse",
    vendor = "Prop Warehouse",
    [".github"] = "Director's Booth",
    assets = "Wardrobe",
    images = "Wardrobe",
    config = "Dressing Room",
    lib = "Under the Stage",
    components = "Costume Rack",
    api = "The Sound Booth",
  },

  -- her studio, shared by every role; each region in regions.lua brings the world of its own role
  places = {
    "The Studio",
    "The Dressing Room",
    "Golden Hour Hallway",
  },

  -- what the thing under the cursor would be in her wardrobe, most specific capture first
  item_categories = {
    { "function.method", "Spell" },
    { "function", "Hex" },
    { "constructor", "Costume" },
    { "type", "Role" },
    { "variable.parameter", "Prop" },
    { "variable.member", "Accessory" },
    { "property", "Accessory" },
    { "constant", "Heirloom" },
    { "boolean", "Heirloom" },
    { "number", "Heirloom" },
    { "module", "Stage" },
    { "keyword", "Cue" },
    { "string", "Line" },
    { "variable", "Item" },
  },

  -- what the editor's chrome says: mode names in the statusline, command line titles, the picker's
  -- preview and the notification titles per level
  chrome = {
    modes = {
      normal = "POSE",
      insert = "SCRIPT",
      visual = "FOCUS",
      replace = "RETOUCH",
      command = "DIRECT",
      terminal = "DARKROOM",
    },
    cmdline = "Direction",
    search = "Search",
    examine = "Close up",
    history = "Contact Sheet",
    -- the explorer's title over the tree
    tree = "Studio",
    notify = {
      info = "Cue",
      warn = "Careful",
      error = "Cut",
      debug = "Note",
      trace = "Script",
    },
  },

  words = {
    traveler = "Partner",
    hub = "Dressing Room",
    sites = "Sets",
    site = "Set",
    sites_found = "sets found",
    no_sites = "No sets yet. Finding the light…",
    rise = "press any key, she's ready",
    choose_region = "Choose Role",
    region_prompt = "Choose her role",
    phantom = "Lines left by %s",
    past_self = "Your own last take",
    salute = "Elizabeth takes a bow for you",
    motion_on = "The scene moves again",
    motion_off = "Freeze frame",
    map = "Map",
    arts = "Commands",
    -- the card hung on the studio door while she rests in the afternoon sun
    intermission = "Intermission",
    back_soon = "Back in five, the show goes on",
    last_run = "Last take",
    -- the results line: the critic's review, the rehearsals saved and the retakes that fixed a line
    rank = "Review",
    saves = "rehearsals",
    fixes = "retakes",
  },
}
