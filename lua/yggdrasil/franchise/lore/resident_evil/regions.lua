-- Raccoon City and beyond, one location per palette. Every palette fills the same catppuccin slots,
-- yellow is the location accent, rosewater is functions, lavender is types, green is strings.
return {
  {
    name = "raccoon_city",
    character = "Claire Redfield",
    portrait = "claire.jpg",
    title = "Raccoon City",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Claire: the angel wing
    -- from the back of her jacket on every title, her bike at the prompt and the radio she kept
    -- calling Leon on
    skin = {
      -- in Ghostty and Neovide: sparks off the asphalt like the bike laid down, rain over the city,
      -- the plain Neon
      terminal = {
        shaders = { "resident_evil/cursor_sparks" },
        fonts = { family = "MonaspiceNe Nerd Font Mono" },
        neovide = { vfx = "torpedo" },
      },
      sigils = {
        ["\u{F06D3}"] = "wing",
      },
      ornament = { "\u{F06D3} ", " \u{F06D3}" },
      glyphs = {
        prompt = "\u{F037C} ",
      },
      cmdline = {
        icon = "\u{F043A}",
      },
      combat = {
        parry = "\u{F09FB}",
        relic = "\u{F06D3}",
        seal = { "\u{F06D3}" },
      },
      tree = {
        left = "\u{F06D3}",
        cleared = "\u{F06D3}",
      },
      music = {
        bar = {
          head = "\u{F06D3}",
        },
        divider = {
          gem = "\u{F06D3}",
        },
      },
      syntax = {
        keyword = {
          color = "red",
          style = { "bold" },
        },
      },
    },
    tagline = "a burning city on its last night",
    -- at night: the city burns brighter after dark
    night = { color = "peach" },
    palette = {
      base = "#0E0908",
      mantle = "#0A0605",
      crust = "#060303",
      surface0 = "#1C1312",
      surface1 = "#261A18",
      surface2 = "#322220",
      overlay0 = "#6E5954",
      overlay1 = "#846B66",
      overlay2 = "#93776F",
      subtext0 = "#B49890",
      subtext1 = "#CFB6AE",
      text = "#ECDCD4",
      -- Claire's crimson room is the accent, errors run hotter and pinker so they never blend in
      yellow = "#E0453E",
      peach = "#E8B06A",
      green = "#A4C8A8",
      teal = "#7CB8AC",
      lavender = "#A8A2DA",
      mauve = "#C894C8",
      red = "#FF6F8A",
      maroon = "#FF8CA0",
      rosewater = "#ECC2B0",
      flamingo = "#E8A090",
      blue = "#7FB4E8",
      sapphire = "#6A9CD8",
      sky = "#9CCCEC",
      pink = "#E890B0",
    },
  },
  {
    name = "rpd",
    character = "Leon S. Kennedy",
    portrait = "leon.jpg",
    title = "Raccoon Police Department",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Leon: the RPD badge on
    -- every title and at the prompt, his pistol at the command line, the knife that parries
    -- anything and the hall's typewriter on every closed fold
    skin = {
      -- in Ghostty and Neovide: the laser sight stays his, the station's hall in long beams of
      -- light
      terminal = {
        backdrop = "rpd",
      },
      sigils = {
        ["\u{F1167}"] = "badge",
        ["\u{F1168}"] = "badge",
      },
      ornament = { "\u{F1167} ", " \u{F1167}" },
      glyphs = {
        prompt = "\u{F1167} ",
      },
      cmdline = {
        icon = "\u{F0703}",
      },
      combat = {
        parry = "\u{F09FB}",
        relic = "\u{F1167}",
        seal = { "\u{F0F2D}" },
      },
      tree = {
        left = "\u{F1168}",
        cleared = "\u{F1167}",
      },
      music = {
        bar = {
          head = "\u{F1167}",
        },
        divider = {
          gem = "\u{F1167}",
        },
      },
    },
    tagline = "rain over the marble main hall",
    -- at night: the emergency lights after the power fails
    night = { color = "red" },
    palette = {
      base = "#0D0A08",
      mantle = "#090705",
      crust = "#050403",
      surface0 = "#1A1511",
      surface1 = "#231C17",
      surface2 = "#2E251E",
      overlay0 = "#685C4F",
      overlay1 = "#7E6F5C",
      overlay2 = "#877962",
      subtext0 = "#A59C82",
      subtext1 = "#BEB69E",
      text = "#E2DCC8",
      -- Leon's leather and amber hair against the sepia rain
      yellow = "#D4975E",
      peach = "#E0B070",
      green = "#9CB87C",
      teal = "#7EAA98",
      lavender = "#A49AC4",
      mauve = "#BC92B4",
      red = "#D2594C",
      maroon = "#E06A58",
      rosewater = "#DCC4A4",
      flamingo = "#D8A08A",
      blue = "#7C9CBC",
      sapphire = "#6A88AA",
      sky = "#98BCCC",
      pink = "#C894A4",
    },
  },
  {
    name = "the_island",
    character = "Ada Wong",
    portrait = "ada.jpg",
    title = "Saddler's Island",
    -- the region's own skin over the franchise's (yggdrasil/skin follow_region): Ada: a rounded frame
    -- as smooth as her exits, the butterfly on every title, her grappling hook at the command line
    -- and butterflies landing on cleared rooms
    skin = {
      -- in Ghostty and Neovide: the grappling hook snaps to every jump, a laser grid and a red
      -- butterfly, the elegant Argon
      terminal = {
        shaders = { "resident_evil/cursor_grapple" },
        backdrop = "the_island",
        fonts = { family = "MonaspiceAr Nerd Font Mono" },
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
      syntax = {
        keyword = {
          color = "red",
          style = { "italic" },
        },
      },
    },
    tagline = "cold wind over Separate Ways",
    -- at night: cold sea wind under no moon
    night = { color = "sapphire" },
    palette = {
      base = "#0A0D10",
      mantle = "#07090C",
      crust = "#040507",
      surface0 = "#151A1F",
      surface1 = "#1C2329",
      surface2 = "#252D35",
      overlay0 = "#56616A",
      overlay1 = "#63747C",
      overlay2 = "#7A8C94",
      subtext0 = "#9AAAB0",
      subtext1 = "#BAC6CA",
      text = "#E0E6E8",
      -- Ada's wine red sweater under a slate sky, errors burn orange to stay apart
      yellow = "#D8466A",
      peach = "#E8B070",
      green = "#9CC496",
      teal = "#76B8B0",
      lavender = "#A8A8E0",
      mauve = "#C49ED6",
      red = "#FF8650",
      maroon = "#FFA070",
      rosewater = "#E4CCC4",
      flamingo = "#E4ACA4",
      blue = "#82AACC",
      sapphire = "#6C94BC",
      sky = "#A4CCDC",
      pink = "#E09CB8",
    },
  },
}
