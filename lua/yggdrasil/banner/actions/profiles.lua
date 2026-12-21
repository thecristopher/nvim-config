-- Presentation belongs to the character's world, including worlds hosted by Elizabeth.
local M = {}

M.elden_ring = {
  style = { look = "band", letterbox = true, rain = true },
  words = {
    felled = "ENEMY FELLED",
    great = "GREAT ENEMY FELLED",
    died = "YOU DIED",
    grace = "LOST GRACE DISCOVERED",
    cleansed = "SCARLET ROT CLEANSED",
  },
}

M.resident_evil = {
  style = {
    look = "monitor",
    label = "STATUS REPORT",
    spacing = false,
    letterbox = false,
    rain = false,
    stagger = 0,
    letter_ms = 180,
    fade_in = 180,
    fade_out = 600,
    duration = 3600,
    band = 0.9,
  },
  words = {
    felled = "THREAT NEUTRALIZED",
    great = "MISSION ACCOMPLISHED",
    died = "YOU ARE DEAD",
    grace = "SAFE ROOM REACHED",
    cleansed = "CONDITION: FINE",
  },
  kinds = {
    felled = { color = "green" },
    died = {
      look = "blackout",
      drip = true,
      band = 1,
      letter_ms = 900,
      fade_in = 1500,
      fade_out = 1400,
      duration = 5600,
    },
  },
}

M.baldurs_gate_3 = {
  style = {
    look = "sigil",
    emblem = "◇",
    reveal = "center",
    letterbox = false,
    rain = false,
    stagger = 45,
    letter_ms = 500,
    fade_in = 550,
    fade_out = 900,
    duration = 4200,
    band = 0.78,
  },
  words = {
    felled = "ENCOUNTER WON",
    great = "QUEST COMPLETE",
    died = "PARTY DEFEATED",
    grace = "CAMP REACHED",
    cleansed = "CURSE LIFTED",
  },
  kinds = { felled = { color = "mauve" }, great = { color = "yellow" } },
}

M.marvel = {
  style = {
    look = "comic",
    emblem = "✧",
    spacing = false,
    letterbox = false,
    rain = false,
    stagger = 0,
    letter_ms = 140,
    fade_in = 120,
    fade_out = 650,
    duration = 3500,
    band = 0.92,
  },
  words = {
    felled = "VILLAIN DEFEATED",
    great = "MISSION COMPLETE",
    died = "HERO DOWN",
    grace = "HEADQUARTERS REACHED",
    cleansed = "REALITY RESTORED",
  },
  kinds = { felled = { color = "peach" }, great = { color = "sky" } },
}

M.dc = {
  style = vim.tbl_extend(
    "force",
    M.marvel.style,
    { emblem = "◇", fade_in = 350, letter_ms = 300 }
  ),
  words = {
    felled = "THREAT CONTAINED",
    great = "MISSION COMPLETE",
    died = "HERO FALLEN",
    grace = "SANCTUARY REACHED",
    cleansed = "BALANCE RESTORED",
  },
  kinds = { felled = { color = "mauve" }, great = { color = "blue" } },
}

M.fatal_fury = {
  style = {
    look = "arena",
    spacing = false,
    letterbox = false,
    rain = false,
    stagger = 0,
    letter_ms = 100,
    fade_in = 100,
    fade_out = 700,
    duration = 3400,
    band = 0.95,
  },
  words = {
    felled = "K.O.",
    great = "YOU WIN",
    died = "ROUND LOST",
    grace = "NEXT STAGE",
    cleansed = "PERFECT",
  },
  kinds = { felled = { color = "peach" }, great = { color = "yellow" } },
}

M.darkstalkers = {
  style = vim.tbl_extend("force", M.baldurs_gate_3.style, {
    emblem = "☽",
    stagger = 60,
    letter_ms = 650,
    fade_in = 700,
    duration = 4600,
  }),
  words = {
    felled = "PREY VANQUISHED",
    great = "DARK VICTORY",
    died = "SOUL LOST",
    grace = "MAKAI REACHED",
    cleansed = "DARKNESS DISPELLED",
  },
  kinds = { felled = { color = "mauve" }, died = { drip = true } },
}

M.dispatch = {
  style = vim.tbl_extend("force", M.resident_evil.style, { label = "DISPATCH / FIELD REPORT" }),
  words = {
    felled = "CALL RESOLVED",
    great = "ALL UNITS CLEAR",
    died = "UNIT DOWN",
    grace = "BACK AT DISPATCH",
    cleansed = "INCIDENT CLEARED",
  },
  kinds = { felled = { color = "sky" }, great = { color = "green" } },
}

return M
