-- Elden Ring: everything the config says and shows while it lives in the Lands Between.
return {
  name = "elden_ring",
  title = "Elden Ring",

  regions = require("yggdrasil.franchise.lore.elden_ring.regions"),
  skin = require("yggdrasil.franchise.lore.elden_ring.skin"),
  voices = require("yggdrasil.franchise.lore.elden_ring.voices"),
  -- the takes said out loud through Fish Audio, see lua/yggdrasil/voice/studio
  script = require("yggdrasil.franchise.lore.elden_ring.script"),
  -- the 8 bit sprites each region pops on a save or a win, see lua/yggdrasil/pixel
  pixels = require("yggdrasil.franchise.lore.elden_ring.pixels"),
  lines = require("yggdrasil.franchise.lore.elden_ring.lines"),
  -- what the HUD calls its keys, tabs and items, see lua/yggdrasil/hud
  hud = require("yggdrasil.franchise.lore.elden_ring.hud"),

  -- which version of each mechanic this world plays
  mechanics = {
    travel = "fog", -- a fog wall rolls over the editor
    boss = "duel", -- a health bar you chip down fix by fix
    status = "grace", -- the breathing grace glyph in the statusline
    rest = "embers", -- embers rise while you rest
    ranking = false, -- no results screen in the Lands Between
    summon = "sign", -- Claude rises from a golden summon sign
    context = "estus", -- what Claude has left is a flask, compacting drinks from it
    aura = "breath", -- the panel breathes in the region's accent while Claude works
  },

  currency = { glyph = "◈", stain = "󰈸" },

  -- back-to-basics: what the HUD calls the daily drills, the coach is the region's character
  coach = {
    training = "Sparring",
    lessons = "Battle Notes",
    -- the final level of a path, staged as a boss fight
    onsite = "Onsite Trial",
    -- the concepts fought so far, as a map of rooms
    concepts = "Incantations",
    -- what is asked before a hint is bought, the price in XP fills the blank
    hint = "Seek a hint for %d XP?",
    buy = "Accept",
    leave = "Decline",
  },

  -- Claude Code's statusline bars and spinner (claude/install.lua merges the verbs into settings)
  claude = {
    bars = { five_hour = "FP", seven_day = "ST" },
    -- the panel's crown (yggdrasil/summon): spirit ashes per helper, the phantom's trail, the flask
    glyphs = {
      crew = "󰊠",
      trail = "󱙝",
      context = "󰂓",
      meter = { full = "◆", empty = "◇" },
      modes = { default = "󰓥", plan = "󰯂", accept = "󰁨", bypass = "󰈸" },
    },
    verbs = {
      "Seeking grace",
      "Two-handing the bug",
      "Rolling through the fog",
      "Reading a message on the ground",
      "Summoning spirit ashes",
      "Parrying the stack trace",
      "Leveling Mind",
      "Asking Melina",
      "Resting at a Site of Grace",
      "Trying finger but hole",
    },
  },

  -- the now playing panel's title and what its lyrics say while they are not there
  music = {
    title = "Song of Grace",
    now_playing = "A new hymn rings",
    loading = "Seeking the verses…",
    missing = "No verses survive for this song",
    instrumental = "A hymn without words",
  },

  -- who guards each region when errors pile up
  bosses = {
    haligtree = "Malenia, Blade of Miquella",
    raya_lucaria = "Rennala, Queen of the Full Moon",
    farum_azula = "Maliketh, the Black Blade",
  },

  -- drift says where particles travel, speed is rows per second,
  -- from and to are the palette slots a particle glows between as it heats up
  weather = {
    haligtree = {
      glyphs = { "·", "󰉊", "󰧰" },
      drift = "fall",
      speed = { 0.8, 2.0 },
      from = "red",
      to = "yellow",
    },
    raya_lucaria = {
      glyphs = { "·", "󰫣", "󰫢" },
      drift = "float",
      speed = { 0.2, 0.6 },
      from = "lavender",
      to = "yellow",
    },
    farum_azula = {
      glyphs = { "·", "󰫣", "󰉁" },
      drift = "float",
      speed = { 0.3, 0.9 },
      from = "lavender",
      to = "yellow",
    },
  },

  -- the CI run of the branch, in the statusline
  ci = { running = "Awaiting the summons", passed = "Summons answered", failed = "Summons lost" },

  -- review threads still open on the branch's PR, left on their lines
  threads = {
    title = "Messages from the Roundtable",
    resolved = "Message heeded",
    none = "No message left unheeded on this PR",
    no_pr = "No Roundtable has gathered for this branch yet",
  },

  -- who guards a merge conflict, and how many conflicted files the repo still holds
  conflict = { boss = "Godrick the Grafted", left = "%d files still grafted" },

  -- every kind of error you cleared becomes a foe you felled
  bestiary = {
    title = "Bestiary",
    empty = "No foes felled here yet",
    enemies = {
      "Wandering Noble",
      "Godrick Soldier",
      "Demi-Human",
      "Giant Crab",
      "Rotten Stray",
      "Crucible Knight",
      "Tree Sentinel",
      "Night's Cavalry",
      "Erdtree Avatar",
      "Ulcerated Tree Spirit",
      "Grafted Scion",
      "Black Knife Assassin",
      "Miranda Flower",
      "Leyndell Knight",
      "Crystalian",
      "Kindred of Rot",
    },
  },

  -- a focus block: the world goes quiet and the block gets its own rank
  expedition = {
    name = "Expedition",
    started = "You set out from the grace for %d minutes",
    ended = "Expedition over",
  },

  -- the days you fought, as a grid
  -- the year card (:Wrapped) names its year with year
  chronicle = { title = "Chronicle of the Tarnished", year = "Your %d in the Lands Between" },

  -- the HUD's trophies: foes felled from the bestiary, the best rank, the days fought and the
  -- longest streak of days in a row, from the chronicle
  trophies = {
    title = "Remembrances",
    felled = "Foes felled",
    rank = "Finest rank",
    days = "Days in the Lands Between",
    streak = "Longest streak",
    empty = "No remembrance yet, Tarnished",
    -- the toast over an unlocked feat, how a cycle past the first is named, and every feat
    unlocked = "Remembrance gained",
    cycle = "Journey %d",
    feats = {
      first_blood = "First Blood",
      hundred_foes = "Hunter of the Lands Between",
      thousand_foes = "Elden Lord's Thousand",
      first_s = "Grace Given",
      ten_s = "Chosen by Grace",
      week_streak = "Seven Graces Lit",
      month_streak = "Lord of the Long Road",
      hundred_days = "Hundred Days Tarnished",
      marathon = "The Long Siege",
      hundred_saves = "Grace Touched a Hundred Times",
      night_shift = "Night's Cavalry",
      new_cycle = "Journey Anew",
    },
  },

  banners = {
    felled = "ENEMY FELLED",
    great = "GREAT ENEMY FELLED",
    died = "YOU DIED",
    grace = "LOST GRACE DISCOVERED",
    cleansed = "SCARLET ROT CLEANSED",
  },

  -- appraisals not included, you will have to imagine the "Good" count yourself
  hub_messages = {
    "Try refactoring, but hole",
    "Praise the green test!",
    "Be wary of null",
    "Liar ahead: TODO",
    "Could this be a race condition?",
    "If only I had a type system...",
    "Merge conflict ahead, therefore try retreat",
    "Visions of production...",
    "Time for git blame",
    "Hidden path ahead: the README",
    "Be wary of Friday deploys",
    "Praise the linter!",
    "Ahh, regex...",
    "Behold, legacy code!",
    "Seek :help",
    "Didn't expect an off by one...",
    "Guidance of grace shall lead the way",
    "Rise, and let grace light your path",
    "Fear not the stack trace, Tarnished",
    "Seek the lands between your functions",
  },

  -- the blanks players fill when they leave a message on a line
  message_templates = {
    "Try %s",
    "Be wary of %s",
    "%s ahead",
    "Praise the %s!",
    "Could this be a %s?",
    "If only I had a %s...",
    "Visions of %s...",
    "Time for %s",
    "Behold, %s!",
    "Seek %s",
    "Didn't expect %s...",
  },

  -- folders every project has get the place that fits them best
  landmarks = {
    tests = "Stranded Graveyard",
    test = "Stranded Graveyard",
    spec = "Stranded Graveyard",
    __tests__ = "Stranded Graveyard",
    docs = "Raya Lucaria Academy",
    scripts = "Roundtable Hold",
    node_modules = "Lake of Rot",
    vendor = "Lake of Rot",
    [".github"] = "Church of Elleh",
    assets = "Siofra River",
    images = "Siofra River",
    config = "Caria Manor",
    lib = "Leyndell, Royal Capital",
    components = "Sellia, Town of Sorcery",
    api = "Bellum Highway",
  },

  places = {
    "Stormhill",
    "Weeping Peninsula",
    "Castle Morne",
    "Liurnia of the Lakes",
    "Caria Manor",
    "Altus Plateau",
    "Mt. Gelmir",
    "Siofra River",
    "Ainsel River",
    "Deeproot Depths",
    "Lake of Rot",
    "Consecrated Snowfield",
    "Mohgwyn Palace",
    "Raya Lucaria Academy",
    "Redmane Castle",
    "Sellia, Town of Sorcery",
    "Dragonbarrow",
    "Murkwater Cave",
    "Stranded Graveyard",
    "Church of Elleh",
    "Gatefront Ruins",
    "Agheel Lake",
    "Shaded Castle",
    "Elphael, Brace of the Haligtree",
    "Volcano Manor",
    "Nokstella, Eternal City",
    "Mountaintops of the Giants",
    "Forbidden Lands",
    "Academy Gate Town",
    "Bellum Highway",
    "Fort Haight",
    "Castle Sol",
    "Ordina, Liturgical Town",
  },

  -- what the thing under the cursor would be in your inventory, most specific capture first
  item_categories = {
    { "function.method", "Sorcery" },
    { "function", "Incantation" },
    { "constructor", "Incantation" },
    { "type", "Talisman" },
    { "variable.parameter", "Ash of War" },
    { "variable.member", "Key Item" },
    { "property", "Key Item" },
    { "constant", "Great Rune" },
    { "boolean", "Great Rune" },
    { "number", "Great Rune" },
    { "module", "Map Fragment" },
    { "keyword", "Spell" },
    { "string", "Note" },
    { "variable", "Item" },
  },

  -- what the editor's chrome says: mode names in the statusline, command line titles, the picker's
  -- preview and the notification titles per level
  chrome = {
    modes = {
      normal = "ROAM",
      insert = "INSCRIBE",
      visual = "LOCK ON",
      replace = "REFORGE",
      command = "INCANT",
      terminal = "SPIRIT",
    },
    cmdline = "Incantation",
    search = "Seek",
    examine = "Inspect",
    history = "Messages Remembered",
    -- the explorer's title over the tree
    tree = "Lands Between",
    notify = {
      info = "Message",
      warn = "Omen",
      error = "Peril",
      debug = "Whisper",
      trace = "Echo",
    },
  },

  words = {
    traveler = "Tarnished",
    hub = "Roundtable Hold",
    sites = "Sites of Grace",
    site = "Site of Grace",
    sites_found = "graces found",
    no_sites = "No graces yet. Scanning your realms…",
    rise = "press any key to rise",
    choose_region = "Choose Region",
    region_prompt = "Choose your region",
    phantom = "Phantom of %s",
    past_self = "Bloodstain of your past self",
    salute = "The Lands Between salute you",
    motion_on = "The Lands Between stir once more",
    motion_off = "The world stands still",
    map = "Map of the Lands Between",
    arts = "Incantations",
    -- the grace menu that waits while you rest
    grace_menu = { "Pass Time", "Level Up", "Memorize Spell", "Flasks", "Sort Chest" },
  },
}
