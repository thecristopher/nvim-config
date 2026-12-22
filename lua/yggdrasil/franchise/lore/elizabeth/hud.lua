-- What the journey calls everything on the HUD: the hub keys as what they carry, the pockets of the
-- satchel, every kind of item with its category and a line in her voice, the trophies' icons and the
-- attributes under the plaque.
return {
  -- every hub key: the name in the description, the short name on its tile, what it does and a line
  -- in her voice
  keys = {
    f = {
      name = "Seek",
      slot = "Seek",
      desc = "Find any file of the project by name.",
      flavor = "Say its name. We'll find it.",
    },
    g = {
      name = "Read the Runes",
      slot = "Runes",
      desc = "Search every line of the project for a word.",
      flavor = "Every world leaves its writing somewhere.",
    },
    r = {
      name = "Footprints",
      slot = "Footprints",
      desc = "Reopen a file you walked through not long ago.",
      flavor = "We were just here. The ground is still warm.",
    },
    p = {
      name = "Waypoints",
      slot = "Waypoints",
      desc = "Cross to another project, its session comes back with you.",
      flavor = "Take my hand before the light closes.",
    },
    e = {
      name = "Branches",
      slot = "Branches",
      desc = "Open the file tree beside the code.",
      flavor = "Every branch leads somewhere worth seeing.",
    },
    o = {
      name = "Uncharted Land",
      slot = "Uncharted",
      desc = "Pick any folder on disk and set out from there.",
      flavor = "No map for this one. Good.",
    },
    n = {
      name = "Blank Page",
      slot = "Blank",
      desc = "Start an empty buffer and write something new.",
      flavor = "A road nobody has walked yet.",
    },
    s = {
      name = "Last Trail",
      slot = "Trail",
      desc = "Bring back the windows and buffers of your last visit here.",
      flavor = "I kept the fire going for you.",
    },
    t = {
      name = "Cross Worlds",
      slot = "Worlds",
      desc = "Cross to another world, with its colors and who she is there.",
      flavor = "Every world on the tree, and I'm in each one.",
    },
    i = {
      name = "Portraits",
      slot = "Portraits",
      desc = "Choose which portrait of her travels with you.",
      flavor = "She has a favorite. She won't say which.",
    },
    D = {
      name = "Turn the Sky",
      slot = "Sky",
      desc = "Hold dawn, day, golden hour or night, or let the hour turn the sky.",
      flavor = "Every world has an hour that suits it.",
    },
    c = {
      name = "Roots",
      slot = "Roots",
      desc = "Look inside this very config.",
      flavor = "What holds the worlds up.",
    },
    b = {
      name = "Training",
      slot = "Training",
      desc = "Face the day's drill with your coach.",
      flavor = "Again. The next world won't go easy on you.",
    },
    d = {
      name = "Quest Board",
      slot = "Quests",
      desc = "Open the desk, where tickets wait.",
      flavor = "Somebody always needs a hand.",
    },
    L = {
      name = "Relics",
      slot = "Relics",
      desc = "Open lazy.nvim, where every plugin lives.",
      flavor = "One from every world we crossed.",
    },
    m = {
      name = "Interpreters",
      slot = "Tongues",
      desc = "Open Mason, where the language servers come from.",
      flavor = "Every world speaks its own language.",
    },
    q = {
      name = "Make Camp",
      slot = "Camp",
      desc = "Close nvim.",
      flavor = "Enough road for today. Stay close.",
    },
    a = {
      name = "World Map",
      slot = "Map",
      desc = "See every room of the project, red wherever work remains.",
      flavor = "Where we've been, and what still waits.",
    },
  },

  -- the satchel's pockets and their icons, the lessons pocket takes coach.lessons and the last one
  -- trophies.title
  tabs = {
    today = "Today",
    tools = "Tools",
    recent = "Footprints",
    keys = "Key Items",
    messages = "Messages",
    regions = "Worlds",
  },
  tab_icons = {
    today = "󰃭",
    tools = "󱌣",
    recent = "󰋚",
    keys = "󰌆",
    messages = "󰋑",
    regions = "◈",
    lessons = "󰂺",
    trophies = "󰆥",
  },

  -- the one item Today shows when nothing waits on you
  today_empty = {
    name = "Open road",
    slot = "Today",
    desc = "Nothing waits on you today. We go wherever you like.",
  },

  -- every kind of item: its category and a line in her voice
  kinds = {
    today = { name = "Errand", flavor = "Something on the way that needs you." },
    action = { name = "Tool", flavor = "Always within reach on the road." },
    recent = { name = "Footprint", flavor = "Fresh. It's yours." },
    branch = { name = "Path", flavor = "Another way this could go." },
    stash = { name = "Cache", flavor = "Buried here until you come back for it." },
    message = { name = "Message", flavor = "Left on the ground for whoever comes next." },
    region = { name = "World", flavor = "Another sky, and me under it." },
    franchise = { name = "Tree", flavor = "Another tree entirely." },
    project = { name = "Waypoint", flavor = "Its light still burns for you." },
    room = { name = "Place", flavor = "A corner of this world, cleared or not." },
    change = { name = "Mark", flavor = "What you changed since you last wrote it down." },
    exit = { name = "Camp", flavor = "Even we have to sleep." },
    trophy = { name = "Keepsake", flavor = "Proof we were there." },
    lesson = { name = "Lesson", flavor = "Something this world can teach you." },
  },

  -- the keepsakes: foes felled, the best rank, the days on the road and the longest stretch
  trophy_icons = {
    title = "󰆥",
    felled = "󰓥",
    rank = "󰓎",
    days = "󰃭",
    streak = "󰋑",
  },

  -- the attributes under the plaque on a small screen
  stats = {
    level = "Rank",
    runes = "Hearts",
    vigor = "Saves",
    mind = "Servers",
    endurance = "Streak",
    arcane = "Fixes",
  },

  -- floats over the satchel for a moment when you use an item
  used = "Used",
}
