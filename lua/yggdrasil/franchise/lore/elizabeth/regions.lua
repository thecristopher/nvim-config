-- The places of the worlds, one palette each, drawn from the light of its own photo. Every
-- palette fills the same catppuccin slots, yellow is the region's accent, rosewater is functions,
-- lavender is types, green is strings. Every photo shares the same golden hour through the
-- window, so peach stays warm in every region while the accent changes with the world. The
-- figure is the whole photo, for views that show her standing, the portrait the crop everything else uses.
local presentation = require("yggdrasil.franchise.lore.elizabeth.presentation")

-- Limgrave at an hour: the page and its panels are the land under that light, the accent the grass
-- it falls on. The gold of Grace stays in the peach slot, a detail and never the light of the page.
local function limgrave(light, base, panel, line, grass)
  local blend = require("yggdrasil.themes.actions").blend
  return {
    color = light,
    palette = {
      base = base,
      mantle = blend("#000000", base, 0.18),
      crust = blend("#000000", base, 0.35),
      surface0 = panel,
      surface1 = line,
      surface2 = blend("#8CC49C", line, 0.09),
      subtext0 = "#AEBFB0",
      subtext1 = "#CAD5C6",
      yellow = grass,
      text = "#E5E8DA",
    },
  }
end

return {
  {
    name = "westview",
    universe = "marvel",
    atlas = { home = "Westview" },
    places = {
      "Yggsgard",
      "Tokyo 2099",
      "Klyntar",
      "Wundagore Mountain",
      "Westview",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Chaos magic doesn't fix off by one errors",
      "Reality Erasure is not a refactor",
      "The timestream holds while her chaos does",
      "The cape is velvet, the code is not",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "HEX", seven_day = "CHAOS" },
      verbs = {
        "Rewriting reality",
        "Weaving a hex",
        "Charging Reality Erasure",
        "Bending the timestream",
      },
    },
    character = "Scarlet Witch",
    portrait = "elizabeth_scarlet_witch.jpg",
    figure = "elizabeth_scarlet_witch_figure.jpg",
    title = "Westview",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Wanda: her tiara on
    -- every title, the chaos hex at the prompt and the parry, and a crown on cleared rooms
    skin = {
      presentation = presentation.westview,
      -- in Ghostty and Neovide: chaos magic braids every jump, a sitcom's scanlines with the hex
      -- curling in
      terminal = {
        shaders = { "elizabeth/cursor_chaos" },
        backdrop = "westview",
        neovide = { vfx = "ripple" },
      },
      sigils = {
        ["\u{F01A5}"] = "tiara",
      },
      ornament = { "\u{F01A5} ", " \u{F01A5}" },
      glyphs = {
        prompt = "\u{F0AC9} ",
        spinner = {
          frames = { "\u{F0ACA}", "\u{F0AC9}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F01A5}",
      },
      approval = { flies = { "\u{F0AC9}", "󰋑", "\u{F0ACA}" } },
      combat = {
        parry = "\u{F0AC9}",
        relic = "\u{F01A5}",
        seal = { "\u{F0AC9}" },
      },
      tree = {
        left = "\u{F0ACA}",
        cleared = "\u{F01A5}",
      },
      music = {
        bar = {
          head = "\u{F01A5}",
        },
        divider = {
          gem = "\u{F01A5}",
        },
      },
      syntax = {
        keyword = {
          color = "red",
          style = { "italic" },
        },
      },
    },
    tagline = "golden hour behind a scarlet hex",
    -- at night: the hex glows once the golden hour is gone
    night = { color = "yellow" },
    palette = {
      base = "#110A0C",
      mantle = "#0C0708",
      crust = "#070405",
      surface0 = "#1F1418",
      surface1 = "#2A1B20",
      surface2 = "#36242A",
      overlay0 = "#6F585E",
      overlay1 = "#856A70",
      overlay2 = "#98797F",
      subtext0 = "#B89A9E",
      subtext1 = "#D2B8BA",
      text = "#EEDDDB",
      -- the velvet cape is the accent, the lilac tights color the types
      yellow = "#E8466A",
      peach = "#EDB874",
      green = "#A8C9A0",
      teal = "#7FBCB0",
      lavender = "#C3A8E8",
      mauve = "#D59AD8",
      red = "#FF7E9E",
      maroon = "#FF9BB2",
      rosewater = "#F0C6BC",
      flamingo = "#E9A296",
      blue = "#86B4EA",
      sapphire = "#6E9CDA",
      sky = "#A2CEEC",
      pink = "#EE92BE",
    },
  },
  {
    name = "separate_ways",
    universe = "resident_evil",
    places = {
      "Salazar Castle",
      "The Village",
      "The Island",
      "Ada's Hideout",
      "Merchant's Corner",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "A grappling hook won't reach that deadline",
      "Ada already knows where the bug is hiding",
      "A red dress and a clean merge",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "HOOK", seven_day = "INTEL" },
      verbs = {
        "Checking the grappling hook",
        "Reading the intel",
        "Smoothing the red dress",
        "Slipping past Leon",
      },
    },
    character = "Ada",
    portrait = "elizabeth_ada.jpg",
    figure = "elizabeth_ada_figure.jpg",
    title = "Separate Ways",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Ada: the butterfly on
    -- every title, her grappling hook at the command line and butterflies landing on cleared rooms
    skin = {
      presentation = presentation.separate_ways,
      -- in Ghostty and Neovide: the grappling hook snaps to every jump, a laser grid and a red
      -- butterfly
      terminal = {
        shaders = { "elizabeth/cursor_grapple" },
        backdrop = "the_island",
        neovide = { vfx = "sonicboom" },
      },
      sigils = {
        ["\u{F1589}"] = "butterfly",
        ["\u{F158A}"] = "butterfly",
      },
      border = "rounded",
      ornament = { "\u{F1589} ", " \u{F1589}" },
      glyphs = {
        prompt = "\u{F1589} ",
        spinner = {
          frames = { "\u{F158A}", "\u{F1589}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F06E2}",
      },
      combat = {
        parry = "\u{F06E2}",
        relic = "\u{F1589}",
        seal = { "\u{F1589}" },
      },
      tree = {
        left = "\u{F158A}",
        cleared = "\u{F1589}",
      },
      music = {
        bar = {
          head = "\u{F1589}",
        },
        divider = {
          gem = "\u{F1589}",
        },
      },
    },
    tagline = "a red dress crossing the castle dark",
    -- at night: the red dress is all the castle dark shows
    night = { color = "yellow" },
    palette = {
      base = "#0C0A0B",
      mantle = "#080708",
      crust = "#040404",
      surface0 = "#191618",
      surface1 = "#221E21",
      surface2 = "#2D282B",
      overlay0 = "#635C60",
      overlay1 = "#776F73",
      overlay2 = "#888085",
      subtext0 = "#A8A0A4",
      subtext1 = "#C4BDC0",
      text = "#E6E0E2",
      -- the ribbed red dress against black leather, errors run pinker so they never blend in
      yellow = "#D9404E",
      peach = "#E2B07C",
      green = "#A0C4A4",
      teal = "#7AB4AA",
      lavender = "#A9A6DC",
      mauve = "#C496C6",
      red = "#FF6E8E",
      maroon = "#FF8EA6",
      rosewater = "#E6C4B8",
      flamingo = "#E0A092",
      blue = "#80AEE0",
      sapphire = "#6896CE",
      sky = "#9CC8E6",
      pink = "#E394B4",
    },
  },
  {
    name = "shadowfell",
    universe = "baldurs_gate_3",
    places = {
      "The Shadowfell",
      "Gauntlet of Shar",
      "The Silent Library",
      "The Nightsong's Prison",
      "Chamber of Loss",
      "House of Grief",
      "Grymforge",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Selûne's light on your diff",
      "Shadowheart doesn't trust that regex",
      "The moon says merge on Monday",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      -- she speaks as Claude Code itself, from the stage of her arc (yggdrasil/claude_ui)
      persona = true,
      bars = { five_hour = "SPELL", seven_day = "MOON" },
      verbs = {
        "Praying to the moon",
        "Raising the hood",
        "Hiding the artefact",
        "Keeping Shar's secrets",
      },
    },
    character = "Shadowheart",
    instinct = "Ten steps? How ambitious.",
    editor = { cursor = "yellow", selection = "mauve", indent = "lavender" },
    portrait = "elizabeth_shadowheart.jpg",
    figure = "elizabeth_shadowheart_figure.jpg",
    -- her other photos in this world, the HUD wears one a day in turn
    looks = {
      { portrait = "elizabeth_shadowheart_2.jpg", figure = "elizabeth_shadowheart_2_figure.jpg" },
      { portrait = "elizabeth_shadowheart_3.jpg", figure = "elizabeth_shadowheart_3_figure.jpg" },
    },
    title = "Shadowfell",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Shadowheart: Shar's
    -- dark disc on every title, the moon turning through its phases while servers load, her shield
    -- for a parry and rooms going from new moon to full
    skin = {
      -- the world that rises in the opening, the HUD and the rest (yggdrasil/opening/actions/scenes)
      scene = "shadowfell",
      presentation = presentation.shadowfell,
      -- in Ghostty and Neovide: Shar's dark moon opens where the cursor lands and over the page,
      -- the solemn Xenon
      terminal = {
        shaders = { "elizabeth/cursor_eclipse" },
        backdrop = "shadowfell",
        fonts = { family = "MonaspiceXe Nerd Font Mono" },
        neovide = { vfx = "ripple" },
      },
      sigils = {
        ["\u{F0F64}"] = "eclipse",
      },
      border = "double",
      ornament = { "\u{F0F64} ", " \u{F0F64}" },
      glyphs = {
        prompt = "\u{F0F64} ",
        spinner = {
          frames = {
            "\u{F0F64}",
            "\u{F0F67}",
            "\u{F0F61}",
            "\u{F0F68}",
            "\u{F0F62}",
            "\u{F0F66}",
            "\u{F0F63}",
            "\u{F0F65}",
          },
          interval = 140,
        },
      },
      cmdline = {
        icon = "\u{F0498}",
      },
      approval = { flies = { "\u{F0F62}", "󰋑", "\u{F0F64}" } },
      combat = {
        parry = "\u{F0498}",
        relic = "\u{F0F64}",
        seal = { "\u{F0F64}" },
      },
      tree = {
        left = "\u{F0F64}",
        cleared = "\u{F0F62}",
      },
      music = {
        bar = {
          head = "\u{F0F64}",
        },
        divider = {
          gem = "\u{F0F64}",
        },
      },
      syntax = {
        keyword = {
          color = "mauve",
          style = { "italic" },
        },
      },
    },
    tagline = "moonlight on silver and old leather",
    -- at night: Selune's moon turns the silver colder
    night = { color = "yellow", palette = { yellow = "#B0C2EE" } },
    palette = {
      base = "#0E0B0A",
      mantle = "#0A0807",
      crust = "#050404",
      surface0 = "#1C1714",
      surface1 = "#26201B",
      surface2 = "#322A24",
      overlay0 = "#675D55",
      overlay1 = "#7C6F64",
      overlay2 = "#908274",
      subtext0 = "#AEA192",
      subtext1 = "#C8BDB0",
      text = "#E6DED4",
      -- the silver of the circlet and the pauldrons over brown leather
      yellow = "#B4C2E6",
      peach = "#D49A66",
      green = "#9DC09A",
      teal = "#7DB2AA",
      lavender = "#A89CD8",
      mauve = "#BC94C4",
      red = "#E8606A",
      maroon = "#F0828A",
      rosewater = "#E2C8B4",
      flamingo = "#D8A08C",
      blue = "#7FA6D6",
      sapphire = "#6890C4",
      sky = "#A0C4E0",
      pink = "#D898B0",
    },
  },
  {
    name = "danger_room",
    universe = "x_men",
    sealed = true,
    atlas = { home = "Danger Room" },
    places = {
      "The Danger Room",
      "Xavier's Mansion",
      "Genosha",
      "Muir Island",
      "Cerebro",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Focus the blade, then focus the diff",
      "The Danger Room resets, your tests should too",
      "Psylocke reads the bug's mind first",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "PSI", seven_day = "BLADE" },
      verbs = {
        "Focusing the psychic blade",
        "Reading the bug's mind",
        "Sharpening the katana",
        "Tying the sash",
      },
    },
    character = "Psylocke",
    coach_note = "Psylocke here is Kwannon, the Japanese Psylocke, not Betsy Braddock: nothing British about her. A ninja raised in the Hand, quiet, disciplined and honorable, fighting with a psychic katana. She speaks in short precise lines with Japanese words slipped in (hai, yoshi, ohayou, sugoi) and calls the learner anata.",
    portrait = "elizabeth_psylocke.jpg",
    figure = "elizabeth_psylocke_figure.jpg",
    title = "Danger Room",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Psylocke, Kwannon of
    -- the Hand: her psychic katana on every title and at the prompt, a ninja at the command line
    -- and sharp corners closing on a symbol
    skin = {
      presentation = presentation.danger_room,
      -- in Ghostty and Neovide: every jump a cut of the psychic katana with the butterfly at its
      -- end, the holographic floor, the sharp Neon
      terminal = {
        shaders = { "elizabeth/cursor_psiblade" },
        backdrop = "danger_room",
        fonts = { family = "MonaspiceNe Nerd Font Mono" },
        neovide = { vfx = "railgun" },
      },
      sigils = {
        ["\u{F09FC}"] = "blade",
        ["\u{F04E5}"] = "blade",
      },
      border = "single",
      ornament = { "\u{F09FC} ", " \u{F09FC}" },
      glyphs = {
        prompt = "\u{F04E5} ",
      },
      cmdline = {
        icon = "\u{F0774}",
      },
      combat = {
        parry = "\u{F09FC}",
        relic = "\u{F0774}",
        seal = { "\u{F09FC}" },
        reticle = { "┏", "┓", "┛", "┗" },
      },
      tree = {
        left = "\u{F09FC}",
        cleared = "\u{F04E5}",
      },
      music = {
        bar = {
          head = "\u{F09FC}",
        },
        divider = {
          gem = "\u{F09FC}",
        },
      },
      syntax = {
        ["function"] = {
          color = "func",
          style = { "bold" },
        },
      },
    },
    tagline = "a psychic blade and a red sash",
    -- at night: the psychic blade lights the room
    night = { color = "yellow" },
    palette = {
      base = "#0B0A12",
      mantle = "#08070D",
      crust = "#040408",
      surface0 = "#181726",
      surface1 = "#211F33",
      surface2 = "#2B2940",
      overlay0 = "#5E5B73",
      overlay1 = "#716E89",
      overlay2 = "#86839F",
      subtext0 = "#A6A3BD",
      subtext1 = "#C3C0D6",
      text = "#E4E2F0",
      -- the indigo suit is the accent, the red sash is the errors
      yellow = "#8C88FF",
      peach = "#EDB874",
      green = "#A0C8A6",
      teal = "#7CB8B4",
      lavender = "#B3A6F0",
      mauve = "#C99AE0",
      red = "#FF5C6C",
      maroon = "#FF8090",
      rosewater = "#EAC6C0",
      flamingo = "#E6A29A",
      blue = "#7FA4F0",
      sapphire = "#6A8EE0",
      sky = "#9EC6EE",
      pink = "#E896C0",
    },
  },
  {
    name = "limbo",
    pr_victories = {
      ["Limbo Imp"] = "[dry] I got your Enter key back. PR {number} is open.",
      Mephisto = "[smug] PR {number} is open, Cris. And you still own your soul.",
      ["S'ym"] = "[dry] He brought fists. We brought a sword. PR {number} is up.",
      ["N'astirh"] = "[amused] I read the fine print. PR {number} is open.",
      Belasco = "[proud] PR {number} is open, Cris. This time I chose the way out.",
    },
    universe = "x_men",
    atlas = { home = "The Citadel" },
    places = {
      "Limbo",
      "Belasco's Throne",
      "The Otherplace",
      "Stepping Discs",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Limbo is closer than your deadline",
      "One stepping disc to the right file",
      "Magik's soulsword cuts dead code",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      persona = true,
      bars = { five_hour = "SOUL", seven_day = "DISC" },
      verbs = {
        "Opening a stepping disc",
        "Drawing the soulsword",
        "Falling through Limbo",
      },
    },
    character = "Magik",
    instinct = "You could have teleported.",
    editor = { cursor = "sky", selection = "blue", indent = "sapphire" },
    portrait = "elizabeth_magik.jpg",
    figure = "elizabeth_magik_figure.jpg",
    title = "Limbo",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Magik: a stepping disc
    -- on every title, Limbo's pentagram at the prompt and the soulsword at the command line and
    -- the parry
    skin = {
      -- the world that rises in the opening, the HUD and the rest (yggdrasil/opening/actions/scenes)
      scene = "limbo",
      presentation = presentation.limbo,
      -- in Ghostty and Neovide: stepping discs close where the cursor left and open where it lands,
      -- Limbo's fire, the rigid Krypton
      terminal = {
        shaders = { "elizabeth/cursor_portal" },
        backdrop = "limbo",
        fonts = { family = "MonaspiceKr Nerd Font Mono" },
        neovide = { vfx = "wireframe" },
      },
      sigils = {
        ["\u{F05EE}"] = "disc",
        ["\u{F04E5}"] = "blade",
      },
      border = "single",
      ornament = { "\u{F05EE} ", " \u{F05EE}" },
      glyphs = {
        prompt = "\u{F1667} ",
      },
      cmdline = {
        icon = "\u{F04E5}",
      },
      approval = { flies = { "\u{F1667}", "󰋑", "\u{F05EE}" } },
      combat = {
        parry = "\u{F04E5}",
        relic = "\u{F05EE}",
        seal = { "\u{F1667}" },
      },
      tree = {
        left = "\u{F1667}",
        cleared = "\u{F05EE}",
      },
      music = {
        bar = {
          head = "\u{F05EE}",
        },
        divider = {
          gem = "\u{F05EE}",
        },
      },
      syntax = {
        keyword = {
          color = "red",
          style = {},
        },
      },
    },
    tagline = "a soulsword lit out of Limbo",
    -- at night: Limbo's fires behind the soulsword
    night = { color = "red" },
    -- red and gold tire the eye sooner than blue: the page is black leather with an ember in it (gold
    -- this dark turns olive) and the gold is worn metal, so the fire stays in the scenes and the code
    -- stays easy to read
    calm = { color = "peach", page = 0.014, main = 0.125, accents = 0.115 },
    palette = {
      base = "#0D0B07",
      mantle = "#090805",
      crust = "#050403",
      surface0 = "#1C1911",
      surface1 = "#272218",
      surface2 = "#322C20",
      overlay0 = "#635D4F",
      overlay1 = "#787161",
      overlay2 = "#908874",
      subtext0 = "#AEA898",
      subtext1 = "#CAC5B9",
      text = "#E9E5DD",
      -- the soulsword's gold is the accent, black leather everywhere else
      yellow = "#F2D64B",
      peach = "#E8A866",
      green = "#A0C8A4",
      teal = "#7CB8B0",
      lavender = "#B0A6E8",
      mauve = "#C99AD8",
      red = "#FF6464",
      maroon = "#FF8A84",
      rosewater = "#EAC6BC",
      flamingo = "#E6A296",
      blue = "#80AEEA",
      sapphire = "#6A96DC",
      sky = "#9EC8EC",
      pink = "#E896BE",
    },
  },
  {
    name = "limgrave",
    universe = "elden_ring",
    places = {
      "Limgrave",
      "Church of Elleh",
      "Stormhill",
      "Gatefront Ruins",
      "Agheel Lake",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Aelith punches flaky tests until they stop flaking",
      "Bug ahead, therefore fist",
      "Fists, footwork and a clean rebase",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      -- she speaks as Claude Code itself, from the stage of her arc (yggdrasil/claude_ui)
      persona = true,
      bars = { five_hour = "FP", seven_day = "VIGOR" },
      verbs = {
        "Resting at grace",
        "Wrapping knuckles for the next boss",
        "Whistling for Torrent",
      },
    },
    character = "Aelith",
    pr_victories = {
      Margit = "[proud] Still got that foolish ambition, Cris? Good. PR {number} is open.",
      ["Godrick the Grafted"] = "[proud] All those hands and he still couldn't stop us. PR {number} is up, Cris.",
      Radahn = "[proud] Look up, Cris. The stars are moving again. PR {number} is open.",
      Godfrey = "[proud] He took my best kick and smiled. So did I. PR {number} is yours, Cris.",
      Rennala = "[proud] Rennala’s down, Cris. PR {number} is open. Your turn to summon a reviewer.",
    },
    instinct = "Try a little shortcut.",
    editor = { cursor = "yellow", selection = "teal", indent = "green", use_surfaces = true },
    -- she comes from no story btb could know, so it has to be told who she is
    coach_note = "Aelith is the learner's own Elden Ring character, a Tarnished he created who starts in Limgrave: her world is the Lands Between, sites of grace, runes, Torrent, the fog gates, Margit and the Erdtree. She fights with the Dryleaf Arts, fists and kicks, never sorcery: blunt and cocky with every bug, the way Toph is, and soft and tender with him.",
    portrait = "elizabeth_aelith.jpg",
    figure = "elizabeth_aelith_figure.jpg",
    -- her other photos in this world, the HUD wears one a day in turn
    looks = {
      { portrait = "elizabeth_aelith_3.jpg", figure = "elizabeth_aelith_3_figure.jpg" },
    },
    title = "Limgrave",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Aelith, his own
    -- Tarnished: the grace on every title, the Dryleaf Arts at the prompt and the parry, Torrent
    -- at the command line and the Erdtree on cleared rooms
    skin = {
      -- the world that rises in the opening, the HUD and the rest (yggdrasil/opening/actions/scenes)
      scene = "limgrave",
      presentation = presentation.limgrave,
      -- in Ghostty and Neovide: the grace's embers and the ring over the Lands Between, his own
      -- Tarnished's, in the Xenon of inscriptions
      terminal = {
        shaders = { "elizabeth/cursor_embers" },
        backdrop = "limgrave",
        fonts = { family = "MonaspiceXe Nerd Font Mono" },
        neovide = { vfx = "pixiedust" },
      },
      sigils = {
        ["\u{F0AE2}"] = "marigold",
      },
      ornament = { "\u{F0AE2} ", " \u{F0AE2}" },
      glyphs = {
        prompt = "\u{F082C} ",
        spinner = {
          frames = { "\u{F0AE3}", "\u{F0AE2}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F15BF}",
      },
      approval = { flies = { "\u{F0AE2}", "󰋑", "\u{F04CE}" } },
      combat = {
        parry = "\u{F082C}",
        relic = "\u{F0AE2}",
        seal = { "\u{F0531}" },
      },
      tree = {
        left = "\u{F0E69}",
        cleared = "\u{F0531}",
      },
      music = {
        bar = {
          head = "\u{F0AE2}",
        },
        divider = {
          gem = "\u{F0AE2}",
        },
      },
      syntax = {
        keyword = {
          color = "teal",
          style = { "bold" },
        },
      },
    },
    tagline = "a Tarnished resting at the first grace",
    dawn = limgrave("teal", "#0F1F1E", "#172A28", "#1F3331", "#A6D0B4"),
    morning = limgrave("green", "#18251B", "#202F24", "#28382C", "#BAD78A"),
    noon = limgrave("green", "#121C13", "#1C281C", "#243124", "#B2D070"),
    afternoon = limgrave("green", "#141B0F", "#1F2719", "#273021", "#BFCB6A"),
    golden = limgrave("green", "#17180B", "#232414", "#2B2D1D", "#D2C468"),
    night = limgrave("teal", "#03171E", "#0B242D", "#152D36", "#9CCDB6"),
    palette = {
      base = "#121C13",
      mantle = "#0F1710",
      crust = "#0C120C",
      surface0 = "#1C281C",
      surface1 = "#243124",
      surface2 = "#2D3E2F",
      overlay0 = "#60735F",
      overlay1 = "#7F947F",
      overlay2 = "#93A793",
      subtext0 = "#AEBFB0",
      subtext1 = "#CAD5C6",
      text = "#E5E8DA",
      yellow = "#B2D070",
      peach = "#E0B56A",
      green = "#8CC49C",
      teal = "#72BCC0",
      lavender = "#B0A6E8",
      mauve = "#C99AD8",
      red = "#F2666A",
      maroon = "#F68A88",
      rosewater = "#EAC6BC",
      flamingo = "#E6A296",
      blue = "#80AEEA",
      sapphire = "#6A96DC",
      sky = "#9EC8EC",
      pink = "#E896BE",
    },
  },
  {
    name = "raccoon_city",
    universe = "resident_evil",
    places = {
      "Raccoon City",
      "Clock Tower",
      "Raccoon City Police Station",
      "Uptown",
      "Dead Factory",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Jill has one more way out of this bug",
      "Jill checks every door before the merge",
      "Nemesis can wait, the tests can't",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "AMMO", seven_day = "HERB" },
      verbs = {
        "Checking the Samurai Edge",
        "Mixing herbs",
        "Outrunning Nemesis",
        "Picking the lock",
      },
    },
    character = "Jill",
    portrait = "elizabeth_jill.jpg",
    figure = "elizabeth_jill_figure.jpg",
    title = "Raccoon City",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Jill: the master of
    -- unlocking, a key on every title and at the prompt, her pistol at the command line and the
    -- knife parry
    skin = {
      presentation = presentation.raccoon_city,
      -- in Ghostty and Neovide: the S.T.A.R.S. laser sight and the rain over the city, in the
      -- typewriter's Krypton
      terminal = {
        shaders = { "elizabeth/cursor_laser" },
        backdrop = "raccoon_city",
        fonts = { family = "MonaspiceKr Nerd Font Mono" },
        neovide = { vfx = "railgun" },
      },
      sigils = {
        ["\u{F04CE}"] = "stars",
      },
      border = "double",
      ornament = { "\u{F04CE} ", " \u{F04CE}" },
      glyphs = {
        prompt = "\u{F04CE} ",
      },
      cmdline = {
        icon = "\u{F0703}",
      },
      combat = {
        parry = "\u{F09FB}",
        relic = "\u{F04CE}",
        seal = { "\u{F0F2D}" },
      },
      tree = {
        left = "\u{F04CE}",
        cleared = "\u{F04CE}",
      },
      music = {
        bar = {
          head = "\u{F04CE}",
        },
        divider = {
          gem = "\u{F04CE}",
        },
      },
    },
    tagline = "a blue top and one last way out",
    -- at night: the blue top under the streetlights
    night = { color = "yellow" },
    palette = {
      base = "#07090D",
      mantle = "#050609",
      crust = "#030405",
      surface0 = "#11151C",
      surface1 = "#181D27",
      surface2 = "#202632",
      overlay0 = "#575E6B",
      overlay1 = "#69707F",
      overlay2 = "#747D90",
      subtext0 = "#98A0AE",
      subtext1 = "#B9BFCA",
      text = "#DDE1E9",
      -- the blue tube top is the accent, the brown boots warm the strings
      yellow = "#5487F0",
      peach = "#EDB874",
      green = "#B8C890",
      teal = "#7CB8B0",
      lavender = "#B0A6E8",
      mauve = "#C99AD8",
      red = "#FF6E86",
      maroon = "#FF8EA2",
      rosewater = "#EAC6BC",
      flamingo = "#E6A296",
      blue = "#8CB4F2",
      sapphire = "#7298E4",
      sky = "#9EC8EC",
      pink = "#E896BE",
    },
  },
  {
    name = "haligtree",
    universe = "elden_ring",
    sealed = true,
    places = {
      "Elphael",
      "Miquella's Haligtree",
      "Haligtree Town",
      "Consecrated Snowfield",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Let the rot bloom somewhere else",
      "Malenia never knew defeat, nor a red build",
      "A waterfowl dance through the diff",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "FOCUS", seven_day = "BLOOM" },
      verbs = {
        "Waiting on the bloom",
        "Dancing like a waterfowl",
        "Adjusting the winged helm",
      },
    },
    character = "Malenia",
    portrait = "elizabeth_malenia.jpg",
    figure = "elizabeth_malenia_figure.jpg",
    -- her other photos in this world, the HUD wears one a day in turn
    looks = {
      { portrait = "elizabeth_malenia_2.jpg", figure = "elizabeth_malenia_2_figure.jpg" },
    },
    title = "Elphael",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Malenia: the scarlet
    -- rot blooming on every title, her sword at the command line and the waterfowl's petals for a
    -- parry
    skin = {
      presentation = presentation.haligtree,
      -- in Ghostty and Neovide: scarlet rot petals fall from every jump, the rot in bloom behind
      -- the code, the Xenon of inscriptions
      terminal = {
        shaders = { "elizabeth/cursor_petals" },
        backdrop = "haligtree",
        fonts = { family = "MonaspiceXe Nerd Font Mono" },
        neovide = { vfx = "torpedo" },
      },
      sigils = {
        ["\u{F0D08}"] = "rot_flower",
        ["\u{F024A}"] = "rot_flower",
      },
      ornament = { "\u{F0D08} ", " \u{F0D08}" },
      glyphs = {
        prompt = "\u{F0D08} ",
        spinner = {
          frames = { "\u{F09F0}", "\u{F024A}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F04E5}",
      },
      combat = {
        parry = "\u{F0D08}",
        relic = "\u{F024A}",
        seal = { "\u{F0D08}" },
      },
      tree = {
        left = "\u{F09F0}",
        cleared = "\u{F024A}",
      },
      music = {
        bar = {
          head = "\u{F0D08}",
        },
        divider = {
          gem = "\u{F0D08}",
        },
      },
      syntax = {
        keyword = {
          color = "red",
          style = { "italic" },
        },
      },
    },
    tagline = "scarlet rot under a winged helm",
    -- at night: the scarlet rot glows brighter once the sun is gone
    night = { color = "red" },
    palette = {
      base = "#0D0D07",
      mantle = "#090905",
      crust = "#050503",
      surface0 = "#1C1C11",
      surface1 = "#262718",
      surface2 = "#313220",
      overlay0 = "#5F604C",
      overlay1 = "#73735C",
      overlay2 = "#8F9074",
      subtext0 = "#ADAE98",
      subtext1 = "#CACAB9",
      text = "#E9E9DD",
      -- the gold of the winged helm is the accent, the scarlet cape is the errors
      yellow = "#D8AE52",
      peach = "#EDB874",
      green = "#B4C48A",
      teal = "#7CB8B0",
      lavender = "#B0A6E8",
      mauve = "#C99AD8",
      red = "#F2505E",
      maroon = "#F67882",
      rosewater = "#EAC6BC",
      flamingo = "#E6A296",
      blue = "#80AEEA",
      sapphire = "#6A96DC",
      sky = "#9EC8EC",
      pink = "#E896BE",
    },
  },
  {
    name = "shiranui",
    universe = "fatal_fury",
    places = {
      "Shiranui Dojo",
      "South Town",
      "Pao Pao Cafe",
      "Mount Shiranui",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Mai fans the flames of a green build",
      "Mai's fan clears the stack trace",
      "Fast, bright and no warnings, Shiranui style",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "POW", seven_day = "GUARD" },
      verbs = {
        "Folding the fan",
        "Throwing the fan",
        "Tying the ribbon",
      },
    },
    character = "Mai",
    coach_note = "Mai here is played in her Japanese version: Shiranui Mai of the Shiranui ninja clan, a loud, playful and flirty onee-san who cheers Nippon ichi and slips Japanese words in (ikuwayo, yatta, mou, ne, sugoi), calling the learner Cris-kun. She still teases about Andy never committing.",
    portrait = "elizabeth_mai.jpg",
    figure = "elizabeth_mai_figure.jpg",
    -- her other photos in this world, the HUD wears one a day in turn
    looks = {
      { portrait = "elizabeth_mai_2.jpg", figure = "elizabeth_mai_2_figure.jpg" },
    },
    title = "Shiranui Dojo",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Mai: her folding fans
    -- on every title and at the parry, the fans' flames at the prompt and a kunoichi at the
    -- command line
    skin = {
      presentation = presentation.shiranui,
      -- in Ghostty and Neovide: her fan's fire climbs from every jump, the dojo's red sun and the
      -- cherry blossoms
      terminal = {
        shaders = { "elizabeth/cursor_flames" },
        backdrop = "shiranui",
        neovide = { vfx = "pixiedust" },
      },
      sigils = {
        ["\u{F0210}"] = "fan",
        ["\u{F0238}"] = "flame",
      },
      ornament = { "\u{F0210} ", " \u{F0210}" },
      glyphs = {
        prompt = "\u{F0238} ",
        spinner = {
          frames = { "\u{F0210}", "\u{F0238}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F0774}",
      },
      combat = {
        parry = "\u{F0210}",
        relic = "\u{F0210}",
        seal = { "\u{F0210}" },
      },
      tree = {
        left = "\u{F0210}",
        cleared = "\u{F0238}",
      },
      music = {
        bar = {
          head = "\u{F0210}",
        },
        divider = {
          gem = "\u{F0210}",
        },
      },
      syntax = {
        keyword = {
          color = "red",
          style = { "bold" },
        },
      },
    },
    tagline = "a crimson silk and a fan of fire",
    -- at night: the fan of fire lights the night
    night = { color = "yellow" },
    palette = {
      base = "#0D0708",
      mantle = "#090505",
      crust = "#050303",
      surface0 = "#1C1112",
      surface1 = "#271819",
      surface2 = "#322021",
      overlay0 = "#6C595A",
      overlay1 = "#806B6C",
      overlay2 = "#907477",
      subtext0 = "#AE989A",
      subtext1 = "#CAB9BB",
      text = "#E9DDDE",
      -- the fire of her fan is the accent, the crimson silk colors the errors
      yellow = "#FF7A42",
      peach = "#EDB874",
      green = "#A0C8A4",
      teal = "#7CB8B0",
      lavender = "#B0A6E8",
      mauve = "#C99AD8",
      red = "#FF5470",
      maroon = "#FF7E92",
      rosewater = "#EAC6BC",
      flamingo = "#E6A296",
      blue = "#80AEEA",
      sapphire = "#6A96DC",
      sky = "#9EC8EC",
      pink = "#F49AC0",
    },
  },
  {
    name = "makai",
    universe = "darkstalkers",
    places = {
      "Makai",
      "Aensland Castle",
      "Feast of the Damned",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Morrigan finds your tests terribly boring, pass them anyway",
      "A bat brought the build report, darling",
      "Soul Fist for every flaky test",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "SOUL", seven_day = "NIGHT" },
      verbs = {
        "Stretching her wings",
        "Yawning at the stack trace",
        "Sending the bats out",
      },
    },
    character = "Morrigan",
    coach_note = "Morrigan is Morrigan Aensland from Darkstalkers: the succubus heir of Makai and the Aensland castle, vain, playful and easily bored, flirting with the learner and calling him darling. She fights with Soul Fist, Shadow Blade and Darkness Illusion, her bats carry her messages, and Jedah is the one she cannot stand.",
    portrait = "elizabeth_morrigan.jpg",
    figure = "elizabeth_morrigan_figure.jpg",
    title = "Makai",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Morrigan: her bats
    -- on every title and at the parry, a flashing heart at the prompt and her castle at the
    -- command line
    skin = {
      presentation = presentation.makai,
      -- in Ghostty and Neovide: hearts trailing the cursor, the full moon over Makai and its bats
      terminal = {
        shaders = { "elizabeth/cursor_hearts" },
        backdrop = "makai",
        neovide = { vfx = "sonicboom" },
      },
      ornament = { "\u{F0B5F} ", " \u{F0B5F}" },
      glyphs = {
        prompt = "\u{F0EF9} ",
        spinner = {
          frames = { "\u{F0B5F}", "\u{F02D1}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F011A}",
      },
      combat = {
        parry = "\u{F0B5F}",
        relic = "\u{F02D1}",
        seal = { "\u{F0B5F}" },
      },
      tree = {
        left = "\u{F0B5F}",
        cleared = "\u{F02D1}",
      },
      music = {
        bar = {
          head = "\u{F0B5F}",
        },
        divider = {
          gem = "\u{F02D1}",
        },
      },
      syntax = {
        keyword = {
          color = "mauve",
          style = { "italic" },
        },
      },
    },
    tagline = "green hair, bat wings and a heart cut out",
    -- at night: Makai's purple sky, her favorite hour
    night = { color = "mauve" },
    palette = {
      base = "#0A070D",
      mantle = "#070509",
      crust = "#040305",
      surface0 = "#17111C",
      surface1 = "#1F1827",
      surface2 = "#292032",
      overlay0 = "#62596C",
      overlay1 = "#766C81",
      overlay2 = "#827490",
      subtext0 = "#A398AE",
      subtext1 = "#C2B9CA",
      text = "#E3DDE9",
      -- her green hair is the accent, the purple of her bodysuit everywhere else
      yellow = "#5ED6B4",
      peach = "#EDB874",
      green = "#A0C8A4",
      teal = "#78C2B6",
      lavender = "#C9A8F6",
      mauve = "#B78AE6",
      red = "#FF4E78",
      maroon = "#FF7E9C",
      rosewater = "#EAC6BC",
      flamingo = "#E6A296",
      blue = "#80AEEA",
      sapphire = "#6A96DC",
      sky = "#9EC8EC",
      pink = "#EE8FC4",
    },
  },
  {
    name = "dispatch",
    universe = "dispatch",
    places = {
      "SDN Headquarters",
      "The Dispatch Floor",
      "The Z-Team Bullpen",
    },
    -- what she says on the HUD while you are in this world
    hub_messages = {
      "Malevola is on call, the bugs are not",
      "Demon on shift, tests on fire, all fine",
      "One sword, zero flaky tests",
    },
    -- Claude Code's bars and spinner while you are in this world
    claude = {
      bars = { five_hour = "SHIFT", seven_day = "HELL" },
      verbs = {
        "Sharpening the sword",
        "Taking the call",
        "Brooding on the rooftop",
      },
    },
    character = "Malevola",
    coach_note = "Malevola is the demon of the Z-Team from Dispatch, the superhero dispatch game: red skin, horns, a tail, yellow eyes and a huge sword. She is deadpan, sarcastic and gothy, bored by everything but loyal to the bone, and she calls the learner dispatcher because he hands out the calls. Shroud is the villain she wants to stab.",
    portrait = "elizabeth_malevola.jpg",
    figure = "elizabeth_malevola_figure.jpg",
    title = "Dispatch",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Malevola: her
    -- horns on every title, the sword at the prompt and the parry, the dispatch headset at the
    -- command line
    skin = {
      presentation = presentation.dispatch,
      -- in Ghostty and Neovide: hellfire trailing the cursor, the city at night with a red glow
      terminal = {
        shaders = { "elizabeth/cursor_flames" },
        backdrop = "dispatch",
        neovide = { vfx = "railgun" },
      },
      ornament = { "\u{F0C6F} ", " \u{F0C6F}" },
      glyphs = {
        prompt = "\u{F04E5} ",
        spinner = {
          frames = { "\u{F0C6F}", "\u{F0238}" },
          interval = 160,
        },
      },
      cmdline = {
        icon = "\u{F02CE}",
      },
      combat = {
        parry = "\u{F04E5}",
        relic = "\u{F0C6F}",
        seal = { "\u{F04E5}" },
      },
      tree = {
        left = "\u{F0238}",
        cleared = "\u{F04E5}",
      },
      music = {
        bar = {
          head = "\u{F0C6F}",
        },
        divider = {
          gem = "\u{F04E5}",
        },
      },
      syntax = {
        keyword = {
          color = "peach",
          style = { "bold" },
        },
      },
    },
    tagline = "horns, a tail and a sword taller than her",
    -- at night: hellfire behind the city
    night = { color = "red" },
    palette = {
      base = "#0D0B07",
      mantle = "#090805",
      crust = "#050403",
      surface0 = "#1C1911",
      surface1 = "#272218",
      surface2 = "#322C20",
      overlay0 = "#635D4F",
      overlay1 = "#787161",
      overlay2 = "#908874",
      subtext0 = "#AEA898",
      subtext1 = "#CAC5B9",
      text = "#E9E5DD",
      -- her yellow demon eyes are the accent, her red skin is the errors
      yellow = "#F5B83D",
      peach = "#F08A5D",
      green = "#A0C8A4",
      teal = "#7CB8B0",
      lavender = "#B0A6E8",
      mauve = "#C99AD8",
      red = "#FF5A4A",
      maroon = "#FF8670",
      rosewater = "#EAC6BC",
      flamingo = "#E8907E",
      blue = "#80AEEA",
      sapphire = "#6A96DC",
      sky = "#9EC8EC",
      pink = "#E896BE",
    },
  },
}
