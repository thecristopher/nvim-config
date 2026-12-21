-- The Lands Between, one region per palette. Every palette fills the same catppuccin slots,
-- yellow is the region accent, rosewater is functions, lavender is types, green is strings.
return {
  {
    name = "haligtree",
    character = "Malenia",
    portrait = "malenia.jpg",
    title = "Haligtree",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Malenia: a thin frame
    -- like her prosthetic arm, the scarlet rot blooming on every title, her sword at the command
    -- line and the waterfowl's petals for a parry
    skin = {
      -- in Ghostty and Neovide: scarlet rot petals fall from every jump, the rot in bloom behind
      -- the code
      terminal = {
        shaders = { "elden_ring/cursor_petals" },
        backdrop = "haligtree",
        neovide = { vfx = "torpedo" },
      },
      sigils = {
        ["\u{F0D08}"] = "rot_flower",
        ["\u{F024A}"] = "rot_flower",
      },
      border = "single",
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
    tagline = "Malenia's scarlet rot and bronze",
    -- at night: the scarlet rot glows brighter once the sun is gone
    night = { color = "red" },
    palette = {
      base = "#0E0A0D",
      mantle = "#0A0709",
      crust = "#060406",
      surface0 = "#1D141B",
      surface1 = "#271B24",
      surface2 = "#332430",
      overlay0 = "#695964",
      overlay1 = "#816C7B",
      overlay2 = "#8E7487",
      subtext0 = "#AF93A8",
      subtext1 = "#CCB0C5",
      text = "#EAD5E4",
      yellow = "#E47FAD",
      peach = "#E0A050",
      green = "#9DB87A",
      teal = "#7FB5A6",
      lavender = "#B394C8",
      mauve = "#C9A0DC",
      red = "#CE5969",
      maroon = "#D9485A",
      rosewater = "#D8B48A",
      flamingo = "#DF9E93",
      blue = "#7FA6C4",
      sapphire = "#6E98B8",
      sky = "#9CCFD8",
      pink = "#DC8B8B",
    },
  },
  {
    name = "raya_lucaria",
    character = "Ranni",
    portrait = "ranni.jpg",
    title = "Raya Lucaria",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Ranni: the academy's
    -- double frame like stained glass, her dark moon on every title, the moon turning through its
    -- phases while servers load and rooms going from new moon to full once cleared
    skin = {
      -- in Ghostty and Neovide: glintstone stars twinkle where the cursor passed, her moon over the
      -- academy, the softer Argon
      terminal = {
        shaders = { "elden_ring/cursor_glintstone" },
        backdrop = "raya_lucaria",
        fonts = { family = "MonaspiceAr Nerd Font Mono" },
      },
      sigils = {
        ["\u{F0F65}"] = "crescent",
      },
      border = "double",
      ornament = { "\u{F0F65} ", " \u{F0F65}" },
      glyphs = {
        prompt = "\u{F0F65} ",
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
        icon = "\u{F1741}",
      },
      combat = {
        parry = "\u{F1741}",
        relic = "\u{F0F65}",
        seal = { "\u{F0F64}" },
      },
      tree = {
        left = "\u{F0F64}",
        cleared = "\u{F0F62}",
      },
      music = {
        bar = {
          head = "\u{F0F65}",
        },
        divider = {
          gem = "\u{F0F65}",
        },
      },
      syntax = {
        keyword = {
          color = "blue",
          style = { "italic" },
        },
        comment = {
          color = "comment",
          style = { "italic" },
        },
      },
    },
    tagline = "Rennala's glintstone and full moon",
    -- at night: Ranni's cold blue moon over the academy
    night = { color = "lavender" },
    palette = {
      base = "#0C0B13",
      mantle = "#09080F",
      crust = "#06050B",
      surface0 = "#191828",
      surface1 = "#211F33",
      surface2 = "#2C2A42",
      overlay0 = "#5E5C7A",
      overlay1 = "#716D93",
      overlay2 = "#8683AB",
      subtext0 = "#A6A4C9",
      subtext1 = "#C3C2E1",
      text = "#E2E1F5",
      yellow = "#A499F7",
      peach = "#E0A86A",
      green = "#8CC7A4",
      teal = "#6FC2C2",
      lavender = "#7FB2F0",
      mauve = "#D09ADD",
      red = "#E05C6B",
      maroon = "#E87482",
      rosewater = "#D0CDED",
      flamingo = "#E2A9C0",
      blue = "#D8B86A",
      sapphire = "#5F8FD0",
      sky = "#8FD6E8",
      pink = "#D99ACB",
    },
  },
  {
    name = "farum_azula",
    character = "Maliketh",
    portrait = "maliketh.jpg",
    title = "Crumbling Farum Azula",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Maliketh: a heavy
    -- frame like the temple's stone, the black flame on every title, Destined Death at the command
    -- line and heavy corners closing on a symbol
    skin = {
      -- in Ghostty and Neovide: the black flame burns along every jump, the crumbling arches in the
      -- storm, the hard Krypton
      terminal = {
        shaders = { "elden_ring/cursor_black_flame" },
        backdrop = "farum_azula",
        fonts = { family = "MonaspiceKr Nerd Font Mono" },
        neovide = { vfx = "railgun" },
      },
      sigils = {
        ["\u{F0238}"] = "flame",
      },
      border = "single",
      ornament = { "\u{F0238} ", " \u{F0238}" },
      glyphs = {
        prompt = "\u{F0238} ",
      },
      cmdline = {
        icon = "\u{F068C}",
      },
      combat = {
        parry = "\u{F0787}",
        relic = "\u{F0238}",
        seal = { "\u{F068C}" },
        reticle = { "┏", "┓", "┛", "┗" },
      },
      tree = {
        left = "\u{F0238}",
        cleared = "\u{F068C}",
      },
      music = {
        bar = {
          head = "\u{F0238}",
        },
        divider = {
          gem = "\u{F0238}",
        },
      },
      syntax = {
        keyword = {
          color = "keyword",
          style = { "bold" },
        },
      },
    },
    tagline = "dusk storms over the dragon temple",
    -- at night: lightning over the temple in the dark
    night = { color = "sky" },
    palette = {
      base = "#0C0A11",
      mantle = "#08070C",
      crust = "#050408",
      surface0 = "#18141F",
      surface1 = "#201A29",
      surface2 = "#2A2235",
      overlay0 = "#645A72",
      overlay1 = "#796B8A",
      overlay2 = "#857699",
      subtext0 = "#A898BB",
      subtext1 = "#C6B8D6",
      text = "#E6DCF0",
      yellow = "#C08AF0",
      peach = "#E8A870",
      green = "#9CC68E",
      teal = "#79C2B8",
      lavender = "#8FB0F0",
      mauve = "#E0A0D8",
      red = "#E8586A",
      maroon = "#F07080",
      rosewater = "#E6CFA8",
      flamingo = "#E4A8A0",
      blue = "#E2C27A",
      sapphire = "#7898D8",
      sky = "#A0D8EA",
      pink = "#E29AC4",
    },
  },
}
