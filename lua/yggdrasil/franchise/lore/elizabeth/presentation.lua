-- Each role gives the shared chrome its own words, rhythm and celebration.
return {
  westview = {
    chrome = {
      modes = {
        normal = "REALITY",
        insert = "WEAVE",
        visual = "HEX",
        replace = "RESHAPE",
        command = "INVOKE",
        terminal = "PORTAL",
      },
      notify = {
        error = "Reality fracture",
        warn = "Unstable hex",
        info = "Hex woven",
        hint = "Whisper",
      },
      cmdline = "Rewrite reality",
      search = "Read the timestream",
    },
    motion = {
      mode_ms = 240,
      fade_ms = 320,
      save_ms = 980,
      easing = "in_out_sine",
    },
    notify = { title_pos = "center", caption = "SCARLET HEX" },
    banners = {
      style = {
        reveal = "center",
        emblem = "✧",
        stagger = 28,
        letter_ms = 360,
      },
    },
  },
  separate_ways = {
    chrome = {
      modes = {
        normal = "COVER",
        insert = "INFILTRATE",
        visual = "TARGET",
        replace = "DISGUISE",
        command = "TRANSMIT",
        terminal = "EXTRACT",
      },
      notify = {
        error = "Cover blown",
        warn = "Exposure risk",
        info = "Intel received",
        hint = "Encrypted lead",
      },
      cmdline = "Transmit orders",
      search = "Trace the target",
    },
    motion = {
      mode_ms = 80,
      fade_ms = 120,
      save_ms = 520,
      easing = "out_cubic",
    },
    notify = { title_pos = "left", caption = "RED BUTTERFLY" },
    banners = {
      style = {
        label = "COVERT / FIELD REPORT",
        fade_in = 140,
        letter_ms = 140,
      },
    },
  },
  moonrise_towers = {
    chrome = {
      modes = {
        normal = "VIGIL",
        insert = "INSCRIBE",
        visual = "BLESS",
        replace = "RENEW",
        command = "PRAY",
        terminal = "CROSS",
      },
      notify = {
        error = "Broken oath",
        warn = "Dark omen",
        info = "Prayer answered",
        hint = "Moon whisper",
      },
      cmdline = "Speak the prayer",
      search = "Seek in moonlight",
    },
    motion = {
      mode_ms = 280,
      fade_ms = 360,
      save_ms = 1100,
      easing = "in_out_sine",
    },
    notify = { title_pos = "center", caption = "MOON PRAYER" },
    banners = {
      style = {
        emblem = "☽",
        reveal = "center",
        stagger = 55,
        letter_ms = 600,
      },
    },
  },
  danger_room = {
    chrome = {
      modes = {
        normal = "STILL",
        insert = "STRIKE",
        visual = "FOCUS",
        replace = "REFORGE",
        command = "CHANNEL",
        terminal = "SHIFT",
      },
      notify = {
        error = "Psychic rupture",
        warn = "Broken focus",
        info = "Mind clear",
        hint = "Echo",
      },
      cmdline = "Channel the blade",
      search = "Sense the thread",
    },
    motion = {
      mode_ms = 90,
      fade_ms = 140,
      save_ms = 560,
      easing = "out_cubic",
    },
    notify = { title_pos = "right", caption = "PSYCHIC BLADE" },
    banners = {
      style = {
        emblem = "◇",
        stagger = 12,
        letter_ms = 170,
        fade_in = 150,
      },
    },
  },
  limbo = {
    chrome = {
      modes = {
        normal = "WARD",
        insert = "CLEAVE",
        visual = "BIND",
        replace = "TEMPER",
        command = "CAST",
        terminal = "STEP",
      },
      notify = {
        error = "Rift breach",
        warn = "Unstable portal",
        info = "Rift sealed",
        hint = "Ember",
      },
      cmdline = "Open a stepping disc",
      search = "Track the rift",
    },
    motion = {
      mode_ms = 110,
      fade_ms = 170,
      save_ms = 620,
      easing = "out_cubic",
    },
    notify = { title_pos = "left", caption = "SOULSWORD" },
    banners = {
      style = {
        emblem = "✧",
        reveal = "center",
        letter_ms = 180,
        fade_in = 180,
      },
    },
  },
  limgrave = {
    chrome = {
      modes = {
        normal = "STANCE",
        insert = "STRIKE",
        visual = "PARRY",
        replace = "COUNTER",
        command = "CHALLENGE",
        terminal = "TRAVEL",
      },
      notify = {
        error = "Stance broken",
        warn = "Guard low",
        info = "Grace restored",
        hint = "Guidance",
      },
      cmdline = "Set your stance",
      search = "Follow grace",
    },
    motion = {
      mode_ms = 100,
      fade_ms = 160,
      save_ms = 580,
      easing = "out_cubic",
    },
    notify = { title_pos = "center", caption = "DRYLEAF ARTS" },
    banners = { style = {
      stagger = 15,
      letter_ms = 230,
      fade_in = 240,
    } },
  },
  raccoon_city = {
    chrome = {
      modes = {
        normal = "READY",
        insert = "ENGAGE",
        visual = "AIM",
        replace = "RELOAD",
        command = "RADIO",
        terminal = "EVAC",
      },
      notify = {
        error = "Critical condition",
        warn = "Biohazard detected",
        info = "All clear",
        hint = "Field note",
      },
      cmdline = "Radio command",
      search = "Sweep the room",
    },
    motion = {
      mode_ms = 70,
      fade_ms = 110,
      save_ms = 480,
      easing = "out_cubic",
    },
    notify = { title_pos = "left", caption = "S.T.A.R.S." },
    banners = {
      style = {
        label = "S.T.A.R.S. / TACTICAL REPORT",
        letter_ms = 120,
        fade_in = 120,
      },
    },
  },
  haligtree = {
    chrome = {
      modes = {
        normal = "POISE",
        insert = "DANCE",
        visual = "BLOOM",
        replace = "RECAST",
        command = "VOW",
        terminal = "PASSAGE",
      },
      notify = {
        error = "Poise broken",
        warn = "Scarlet rot",
        info = "Bloom complete",
        hint = "Grace",
      },
      cmdline = "Make the vow",
      search = "Seek the Haligtree",
    },
    motion = {
      mode_ms = 260,
      fade_ms = 340,
      save_ms = 1040,
      easing = "in_out_sine",
    },
    notify = { title_pos = "center", caption = "SCARLET BLOOM" },
    banners = {
      style = {
        reveal = "center",
        stagger = 60,
        letter_ms = 650,
        fade_in = 650,
      },
    },
  },
  azarath = {
    chrome = {
      modes = {
        normal = "CALM",
        insert = "CHANNEL",
        visual = "BIND",
        replace = "RESTORE",
        command = "CHANT",
        terminal = "PHASE",
      },
      notify = {
        error = "Control lost",
        warn = "Darkness stirs",
        info = "Balance restored",
        hint = "Premonition",
      },
      cmdline = "Azarath Metrion Zinthos",
      search = "Read the shadows",
    },
    motion = {
      mode_ms = 300,
      fade_ms = 380,
      save_ms = 1200,
      easing = "in_out_sine",
    },
    notify = { title_pos = "center", caption = "AZARATH" },
    banners = {
      style = {
        reveal = "center",
        emblem = "◇",
        letter_ms = 650,
        fade_in = 700,
      },
    },
  },
  shiranui = {
    chrome = {
      modes = {
        normal = "GUARD",
        insert = "COMBO",
        visual = "FEINT",
        replace = "COUNTER",
        command = "CALL",
        terminal = "DASH",
      },
      notify = {
        error = "Guard break",
        warn = "Rival incoming",
        info = "Perfect finish",
        hint = "Opening",
      },
      cmdline = "Call the next move",
      search = "Read the opponent",
    },
    motion = {
      mode_ms = 60,
      fade_ms = 100,
      save_ms = 420,
      easing = "out_cubic",
    },
    notify = { title_pos = "right", caption = "SHIRANUI RYU" },
    banners = { style = {
      stagger = 0,
      letter_ms = 80,
      fade_in = 80,
    } },
  },
  makai = {
    chrome = {
      modes = {
        normal = "LURK",
        insert = "CHARM",
        visual = "ENTHRALL",
        replace = "RESHAPE",
        command = "BECKON",
        terminal = "FLIGHT",
      },
      notify = {
        error = "Dream shattered",
        warn = "Nightmare stirs",
        info = "Dream restored",
        hint = "Night whisper",
      },
      cmdline = "Whisper to the night",
      search = "Follow the dream",
    },
    motion = {
      mode_ms = 320,
      fade_ms = 400,
      save_ms = 1240,
      easing = "in_out_sine",
    },
    notify = { title_pos = "center", caption = "MIDNIGHT WINGS" },
    banners = {
      style = {
        emblem = "☽",
        reveal = "center",
        stagger = 65,
        letter_ms = 700,
      },
    },
  },
  dispatch = {
    chrome = {
      modes = {
        normal = "STANDBY",
        insert = "DEPLOY",
        visual = "ASSESS",
        replace = "REROUTE",
        command = "DISPATCH",
        terminal = "RETURN",
      },
      notify = {
        error = "Unit down",
        warn = "Escalation",
        info = "Call resolved",
        hint = "Incoming lead",
      },
      cmdline = "Dispatch an order",
      search = "Locate the incident",
    },
    motion = {
      mode_ms = 120,
      fade_ms = 180,
      save_ms = 660,
      easing = "out_cubic",
    },
    notify = { title_pos = "left", caption = "HELLFIRE UNIT" },
    banners = {
      style = {
        label = "HELLFIRE / INCIDENT REPORT",
        letter_ms = 210,
        fade_in = 210,
      },
    },
  },
}
