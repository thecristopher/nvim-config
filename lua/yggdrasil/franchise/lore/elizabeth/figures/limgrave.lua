-- The bosses of Limgrave's ladder, see init.lua beside this file for how a figure is drawn.
return {
  ["Margit"] = {
    colors = {
      cloak = { "overlay0", "peach", 0.3 },
      hide = { "overlay0", "peach", 0.35 },
      hair = { "overlay2", "text", 0.35 },
      horn = { "peach", "text", 0.35 },
      wood = { "peach", "surface2", 0.35 },
      eye = { "yellow", "text", 0.35 },
    },
    parts = {
      -- the tail curls out behind the cloak
      {
        path = "M 22 88 Q 44 96 54 78 Q 60 64 52 54",
        tone = "hide",
        stroke = 2.6,
        taper = 0.6,
        light = 0.6,
        sway = { x = 22, y = 88, turn = 0.07, beat = 1900 },
      },
      -- the hunched cloak, torn at the hem
      {
        path = "M -6 22 Q -24 14 -36 28 Q -45 42 -44 62 Q -44 82 -50 97 L -41 91 L -37 100 L -28 92 L -22 100 L -12 93 L -4 100 L 5 92 L 13 100 L 22 92 L 30 99 L 36 90 L 46 96 Q 40 78 41 60 Q 43 38 33 25 Q 22 13 6 21 Q 0 24 -6 22",
        tone = "cloak",
        fill = 0.45,
        edge = 1,
        light = 0.62,
      },
      -- the dark between its folds
      {
        path = "M -12 40 Q -17 66 -19 94 L 15 94 Q 14 66 11 40 Q 0 48 -12 40",
        tone = "hide",
        fill = 0.16,
        edge = 0.55,
        light = 0.5,
      },
      { path = "M -29 32 Q -34 58 -33 88", tone = "cloak", stroke = 0.5, light = 0.85 },
      { path = "M 26 30 Q 31 56 29 88", tone = "cloak", stroke = 0.5, light = 0.85 },
      { path = "M -3 56 Q -5 74 -4 92", tone = "hide", stroke = 0.4, light = 0.6 },
      -- horns, a thicket on one side and stumps on the other
      { path = "M 5 14 Q 14 8 13 -2", tone = "horn", stroke = 2, taper = 0.5, light = 0.9 },
      { path = "M 8 16 Q 22 13 23 1", tone = "horn", stroke = 2, taper = 0.5, light = 0.8 },
      { path = "M 9 19 Q 25 22 32 10", tone = "horn", stroke = 1.8, taper = 0.5, light = 0.75 },
      { path = "M 2 12 Q 5 5 2 -1", tone = "horn", stroke = 1.6, taper = 0.5, light = 0.9 },
      { path = "M -7 14 Q -13 11 -14 5", tone = "horn", stroke = 1.7, taper = 0.7, light = 0.8 },
      -- the mane falls around the face down to the chest
      {
        path = "M -9 13 Q -17 24 -16 40 L -12 37 L -10 48 L -5 43 L -1 56 L 3 44 L 8 49 L 10 37 L 15 41 Q 16 24 9 13 Q 0 7 -9 13",
        tone = "hair",
        fill = 0.55,
        edge = 0.9,
        light = 0.7,
      },
      {
        path = "M -7 18 Q -9 28 -3 34 L 3 34 Q 8 28 7 18 Q 0 13 -7 18",
        tone = "hide",
        fill = 0.12,
        edge = 0.6,
        light = 0.5,
      },
      { path = "M -6 20 L -1 23 L 1 23 L 6 20", tone = "hair", stroke = 0.7, light = 1 },
      -- the staff, gnarled and taller than anyone who meets it
      {
        path = "M -41 100 Q -38 76 -42 54 Q -46 34 -41 16 Q -38 6 -46 2 Q -54 0 -55 8 Q -54 15 -48 12",
        tone = "wood",
        stroke = 1.9,
        taper = 1.4,
        light = 0.85,
        sway = { x = -41, y = 58, turn = 0.05, beat = 2300 },
      },
      -- the arm that holds it
      {
        path = "M -31 34 Q -45 40 -48 52 L -44 59 L -37 58 Q -34 50 -24 47 Q -24 38 -31 34",
        tone = "hide",
        fill = 0.5,
        edge = 0.9,
        light = 0.65,
      },
    },
    eyes = { { x = -3.4, y = 25 }, { x = 3.4, y = 25 } },
  },
  -- the golden mane, the axe, every arm he took and the dragon he grafted last
  ["Godrick the Grafted"] = {
    colors = {
      robe = { "overlay0", "green", 0.3 },
      skin = { "overlay1", "peach", 0.45 },
      hair = { "peach", "text", 0.3 },
      gold = { "peach", "text", 0.1 },
      steel = { "overlay2", "text", 0.4 },
      scale = { "overlay1", "red", 0.4 },
      eye = { "yellow", "text", 0.4 },
    },
    parts = {
      -- the grafted arms reach out behind him
      {
        path = "M -18 34 Q -34 22 -44 8 L -48 4 M -44 8 L -43 1 M -44 8 L -50 9",
        tone = "skin",
        light = 0.6,
        stroke = 2.4,
        taper = 0.7,
        sway = { x = -18, y = 34, turn = 0.06, beat = 2100 },
      },
      {
        path = "M -20 38 Q -40 34 -54 22 L -59 20 M -54 22 L -56 15 M -54 22 L -59 25",
        tone = "skin",
        light = 0.6,
        stroke = 2.4,
        taper = 0.7,
        sway = { x = -20, y = 38, turn = 0.05, beat = 1700 },
      },
      {
        path = "M -20 46 Q -42 50 -56 44 L -61 45 M -56 44 L -61 40",
        tone = "skin",
        light = 0.55,
        stroke = 2.2,
        taper = 0.7,
        sway = { x = -20, y = 46, turn = 0.06, beat = 2400 },
      },
      {
        path = "M 14 32 Q 22 16 24 4 L 22 -1 M 24 4 L 27 -2 M 24 4 L 30 3",
        tone = "skin",
        light = 0.6,
        stroke = 2.2,
        taper = 0.7,
        sway = { x = 14, y = 32, turn = 0.06, beat = 1900 },
      },
      -- the robe, wide as a tent
      {
        path = "M -14 26 Q -30 30 -32 50 Q -36 78 -46 98 L -34 94 L -26 100 L -14 94 L -4 100 L 8 94 L 18 100 L 28 94 L 42 98 Q 34 76 32 50 Q 30 30 14 26 Q 0 34 -14 26",
        tone = "robe",
        fill = 0.42,
        edge = 1,
        light = 0.6,
      },
      {
        path = "M -9 34 Q -12 66 -16 95 L 14 95 Q 11 66 9 34 Q 0 42 -9 34",
        tone = "skin",
        fill = 0.2,
        edge = 0.6,
        light = 0.5,
      },
      {
        path = "M -20 36 Q -26 64 -30 92",
        tone = "robe",
        light = 0.9,
        stroke = 0.5,
        mirror = true,
      },
      { path = "M -22 58 Q 0 66 22 58", tone = "gold", light = 0.85, stroke = 1.3 },
      -- the dragon he wears as an arm
      {
        path = "M 22 36 Q 40 34 44 48 Q 46 56 40 62",
        tone = "scale",
        light = 0.7,
        stroke = 5,
        taper = 4,
      },
      {
        path = "M 33 58 Q 36 48 46 50 L 66 58 L 65 64 L 48 66 L 63 76 L 58 81 Q 44 80 36 72 Q 32 66 33 58",
        tone = "scale",
        fill = 0.55,
        edge = 1,
        light = 0.85,
      },
      {
        path = "M 63 64 L 61 69 L 58 65 L 56 70 L 53 66 M 60 76 L 59 71 L 56 74",
        tone = "steel",
        stroke = 0.8,
        light = 1,
      },
      { path = "M 45 55 L 48 57", tone = "gold", stroke = 1.3, light = 1 },
      {
        path = "M 38 52 Q 32 46 33 38 M 43 50 Q 40 42 44 36",
        tone = "gold",
        stroke = 1.4,
        taper = 0.4,
        light = 0.9,
      },
      -- the axe
      {
        path = "M -46 100 L -37 6",
        tone = "gold",
        stroke = 1.4,
        light = 0.85,
        sway = { x = -40, y = 60, turn = 0.04, beat = 2300 },
      },
      {
        path = "M -41 14 Q -50 14 -58 4 Q -64 20 -57 38 Q -50 28 -43 28 L -41 14",
        tone = "steel",
        fill = 0.6,
        edge = 1,
        light = 0.9,
        sway = { x = -40, y = 60, turn = 0.04, beat = 2300 },
      },
      {
        path = "M -37 14 Q -30 14 -23 6 Q -17 20 -24 38 Q -31 29 -39 28 L -37 14",
        tone = "steel",
        fill = 0.6,
        edge = 1,
        light = 0.9,
        sway = { x = -40, y = 60, turn = 0.04, beat = 2300 },
      },
      { path = "M -22 38 Q -36 44 -41 58", tone = "skin", stroke = 4, taper = 2.6, light = 0.75 },
      -- the face under the crown
      {
        path = "M -10 14 Q -18 26 -17 42 L -12 38 L -9 46 L -4 41 L 0 48 L 5 41 L 9 46 L 12 38 L 17 42 Q 18 26 10 14 Q 0 8 -10 14",
        tone = "hair",
        fill = 0.6,
        edge = 1,
        light = 0.8,
      },
      {
        path = "M -7 17 Q -8 29 0 34 Q 8 29 7 17 Q 0 14 -7 17",
        tone = "skin",
        fill = 0.3,
        edge = 0.7,
        light = 0.6,
      },
      {
        path = "M -10 15 L -13 4 L -7 9 L -4 0 L 0 7 L 4 0 L 7 9 L 13 4 L 10 15 Q 0 11 -10 15",
        tone = "gold",
        fill = 0.7,
        edge = 1,
        light = 0.9,
      },
      { path = "M -5 21 L -1 23 M 5 21 L 1 23", tone = "hair", light = 1, stroke = 0.6 },
    },
    eyes = { { x = -3, y = 24 }, { x = 3, y = 24 } },
  },
  -- the full moon behind her, the tall crown and the egg she never lets go
  ["Rennala"] = {
    colors = {
      moon = { "sky", "text", 0.4 },
      robe = { "overlay0", "sapphire", 0.45 },
      veil = { "overlay2", "sky", 0.4 },
      gold = { "peach", "text", 0.2 },
      skin = { "rosewater", "overlay2", 0.35 },
      amber = { "peach", "yellow", 0.3 },
      eye = { "sky", "text", 0.5 },
    },
    parts = {
      -- the moon
      {
        path = "M 0 -4 Q 22 -4 38 12 Q 48 26 46 42 Q 42 62 24 72 Q 0 82 -24 72 Q -42 62 -46 42 Q -48 26 -38 12 Q -22 -4 0 -4",
        tone = "moon",
        fill = 0.2,
        edge = 0.9,
        light = 0.5,
      },
      {
        path = "M -26 14 Q -18 10 -14 16 Q -18 22 -26 20 Q -29 17 -26 14 M 22 50 Q 30 46 34 52 Q 30 60 23 57 Q 20 54 22 50",
        tone = "moon",
        fill = 0.34,
        edge = 0.5,
        light = 0.5,
      },
      -- the dress spreads over the floor
      {
        path = "M -8 38 Q -17 42 -16 56 Q -22 76 -46 92 Q -54 98 -44 100 L 44 100 Q 54 98 46 92 Q 22 76 16 56 Q 17 42 8 38 Q 0 42 -8 38",
        tone = "robe",
        fill = 0.5,
        edge = 1,
        light = 0.65,
      },
      { path = "M -9 60 Q -14 82 -28 98", tone = "veil", light = 0.8, stroke = 0.6, mirror = true },
      { path = "M -3 62 Q -4 82 -8 99", tone = "veil", light = 0.8, stroke = 0.6, mirror = true },
      -- her sleeves close around the egg
      {
        path = "M -12 42 Q -24 50 -22 62 Q -18 72 -8 66 L -3 60 Q -12 58 -10 48 Q -8 42 -12 42",
        tone = "robe",
        fill = 0.6,
        edge = 1,
        light = 0.75,
        mirror = true,
      },
      {
        path = "M 0 49 Q 7 52 7 60 Q 6 67 0 68 Q -6 67 -7 60 Q -7 52 0 49",
        tone = "amber",
        fill = 0.8,
        edge = 1,
        light = 1,
      },
      -- the veil and the crown
      {
        path = "M -9 18 Q -15 34 -13 50 L -8 46 L -6 38 L 6 38 L 8 46 L 13 50 Q 15 34 9 18 Q 0 12 -9 18",
        tone = "veil",
        fill = 0.5,
        edge = 0.9,
        light = 0.7,
      },
      {
        path = "M -5 20 Q -6 31 0 35 Q 6 31 5 20 Q 0 17 -5 20",
        tone = "skin",
        fill = 0.4,
        edge = 0.9,
        light = 0.8,
      },
      {
        path = "M -9 20 L -12 -6 Q 0 -13 12 -6 L 9 20 Q 0 15 -9 20",
        tone = "gold",
        fill = 0.45,
        edge = 1,
        light = 0.9,
      },
      {
        path = "M 3 -7 Q -7 -6 -7 2 Q -6 10 4 9 Q -2 6 -2 1 Q -2 -4 3 -7",
        tone = "moon",
        fill = 1,
        edge = 1,
        light = 1,
      },
      { path = "M -10 14 Q 0 10 10 14", tone = "gold", stroke = 0.6, light = 1 },
    },
    eyes = { { x = -2.6, y = 26 }, { x = 2.6, y = 26 } },
  },
  -- the red mane, the lion on his helm, two slabs of a sword and the small horse he never left
  ["Radahn"] = {
    colors = {
      mane = { "red", "peach", 0.35 },
      plate = { "overlay1", "peach", 0.3 },
      gold = { "peach", "text", 0.2 },
      steel = { "overlay2", "text", 0.35 },
      horse = { "overlay0", "text", 0.2 },
      star = { "mauve", "text", 0.45 },
      eye = { "yellow", "text", 0.45 },
    },
    parts = {
      -- the stars he holds in place
      {
        path = "M -50 -2 L -48 2 L -44 4 L -48 6 L -50 10 L -52 6 L -56 4 L -52 2 L -50 -2",
        tone = "star",
        fill = 0.9,
        edge = 1,
        light = 1,
      },
      {
        path = "M 46 -8 L 48 -4 L 52 -2 L 48 0 L 46 4 L 44 0 L 40 -2 L 44 -4 L 46 -8",
        tone = "star",
        fill = 0.9,
        edge = 1,
        light = 1,
      },
      {
        path = "M -34 -8 L -31 -8 M 30 -14 L 33 -14 M 58 14 L 61 14 M -62 20 L -59 20",
        tone = "star",
        stroke = 1.2,
        light = 0.9,
      },
      -- the mane pours down his back like a banner on fire
      {
        path = "M -8 6 Q -28 4 -36 22 Q -44 36 -38 54 L -46 66 L -34 64 L -34 74 L -24 66 L 24 66 L 34 76 L 34 64 L 47 68 L 38 54 Q 44 36 36 22 Q 28 4 8 6 Q 0 2 -8 6",
        tone = "mane",
        fill = 0.4,
        edge = 0.95,
        light = 0.7,
      },
      {
        path = "M -20 14 Q -34 32 -32 58 M -14 12 Q -25 34 -24 60",
        tone = "mane",
        stroke = 0.6,
        light = 1,
        mirror = true,
      },
      -- Leonard, far too small for him
      {
        path = "M -15 80 Q -17 90 -15 100 L -11 100 L -10 90 L 10 90 L 11 100 L 15 100 Q 17 90 15 80 Q 0 74 -15 80",
        tone = "horse",
        fill = 0.4,
        edge = 0.9,
        light = 0.6,
      },
      {
        path = "M -5 76 Q -7 82 -5 90 L -3 97 L 3 97 L 5 90 Q 7 82 5 76 L 4 71 L 2 75 L -2 75 L -4 71 L -5 76",
        tone = "horse",
        fill = 0.6,
        edge = 1,
        light = 0.85,
      },
      {
        path = "M -3 83 L -2 84 M 3 83 L 2 84 M -1.5 94 L 1.5 94",
        tone = "gold",
        stroke = 0.8,
        light = 1,
      },
      -- the swords, one in each fist, heavy and toothed
      {
        path = "M 43 62 L 49 60 Q 62 34 60 4 L 67 -8 Q 74 24 64 50 L 57 66 L 47 70 L 43 62",
        tone = "steel",
        fill = 0.5,
        edge = 1,
        light = 0.9,
        mirror = true,
        sway = { x = 44, y = 64, turn = 0.04, beat = 2400 },
      },
      {
        path = "M 55 56 Q 65 32 65 8",
        tone = "star",
        stroke = 0.8,
        light = 1,
        mirror = true,
        sway = { x = 44, y = 64, turn = 0.04, beat = 2400 },
      },
      -- arms like towers
      {
        path = "M 26 40 Q 42 44 45 64",
        tone = "plate",
        stroke = 8,
        taper = 5,
        light = 0.75,
        mirror = true,
      },
      -- the breastplate, and the war skirt spread over the saddle
      {
        path = "M -20 34 Q -26 50 -18 62 L -28 82 L -14 78 L -6 84 L 0 78 L 6 84 L 14 78 L 28 82 L 18 62 Q 26 50 20 34 Q 0 42 -20 34",
        tone = "plate",
        fill = 0.5,
        edge = 1,
        light = 0.7,
      },
      { path = "M -18 62 Q 0 68 18 62", tone = "gold", stroke = 1.6, light = 0.95 },
      {
        path = "M -14 46 Q -7 52 0 48 M -11 55 Q -6 58 0 56",
        tone = "gold",
        stroke = 0.7,
        light = 0.9,
        mirror = true,
      },
      -- lions for shoulders
      {
        path = "M 14 32 Q 24 24 34 30 Q 42 38 36 48 L 31 45 L 27 50 L 22 45 L 16 46 Q 11 40 14 32",
        tone = "gold",
        fill = 0.55,
        edge = 1,
        light = 0.85,
        mirror = true,
      },
      -- the helm and its crest
      {
        path = "M -4 5 Q -13 -1 -9 -9 Q -4 -5 0 -11 Q 4 -5 9 -9 Q 13 -1 4 5 Q 0 2 -4 5",
        tone = "mane",
        fill = 0.7,
        edge = 1,
        light = 0.95,
        sway = { x = 0, y = 5, turn = 0.06, beat = 1900 },
      },
      {
        path = "M -11 18 Q -13 6 0 3 Q 13 6 11 18 L 9 33 L 4 30 L 0 38 L -4 30 L -9 33 L -11 18",
        tone = "gold",
        fill = 0.6,
        edge = 1,
        light = 0.85,
      },
      {
        path = "M -7 19 L -1 21 L 0 31 L 1 21 L 7 19 L 6 25 L 2 26 L 0 34 L -2 26 L -6 25 L -7 19",
        tone = "horse",
        fill = 0.05,
        edge = 0.6,
        light = 0.5,
      },
    },
    eyes = { { x = -4, y = 22.5 }, { x = 4, y = 22.5 } },
  },
  -- the first lord, bare to the waist, the old crown, the axe and the lion that holds his fury
  ["Godfrey"] = {
    colors = {
      skin = { "overlay1", "peach", 0.4 },
      hair = { "overlay2", "text", 0.55 },
      gold = { "peach", "text", 0.15 },
      lion = { "peach", "overlay2", 0.5 },
      cloth = { "overlay0", "red", 0.3 },
      steel = { "overlay2", "text", 0.35 },
      eye = { "yellow", "text", 0.5 },
    },
    parts = {
      -- the axe, planted beside him
      { path = "M -45 100 L -42 2", tone = "steel", stroke = 1.8, light = 0.85 },
      {
        path = "M -43 8 Q -54 6 -62 -4 Q -70 16 -61 38 Q -53 28 -43 27 L -43 8",
        tone = "steel",
        fill = 0.55,
        edge = 1,
        light = 0.9,
      },
      {
        path = "M -41 8 Q -33 6 -28 -2 Q -22 16 -29 34 Q -34 27 -41 27 L -41 8",
        tone = "steel",
        fill = 0.55,
        edge = 1,
        light = 0.9,
      },
      { path = "M -61 6 Q -64 17 -59 28", tone = "gold", stroke = 0.8, light = 1 },
      -- Serosh, a ghost of a lion over his shoulder
      {
        path = "M 14 30 Q 10 14 18 4 L 20 -6 L 27 -1 Q 36 -5 43 0 L 50 -4 L 51 7 Q 60 16 56 30 L 61 40 L 53 42 L 52 54 L 44 48 L 38 58 L 32 48 L 22 48 Q 14 42 14 30",
        tone = "lion",
        fill = 0.35,
        edge = 1,
        light = 0.75,
        sway = { x = 30, y = 48, turn = 0.03, beat = 2600 },
      },
      {
        path = "M 27 12 Q 36 6 45 12 Q 48 20 44 27 L 42 36 Q 36 41 30 36 L 28 27 Q 24 20 27 12",
        tone = "lion",
        fill = 0.7,
        edge = 1,
        light = 0.95,
        sway = { x = 30, y = 48, turn = 0.03, beat = 2600 },
      },
      {
        path = "M 30 18 L 34 20 M 42 18 L 38 20 M 34 27 L 38 27 L 36 30 L 34 27 M 36 30 L 36 33 M 31 34 Q 36 37 41 34",
        tone = "cloth",
        stroke = 1.1,
        light = 0.5,
        sway = { x = 30, y = 48, turn = 0.03, beat = 2600 },
      },
      -- the war skirt and its furs
      {
        path = "M -19 64 Q -25 82 -30 98 L -20 94 L -14 100 L -6 94 L 0 100 L 6 94 L 14 100 L 20 94 L 30 98 Q 25 82 19 64 Q 0 72 -19 64",
        tone = "cloth",
        fill = 0.45,
        edge = 1,
        light = 0.65,
      },
      { path = "M -10 72 Q -13 84 -14 96", tone = "cloth", stroke = 0.6, light = 1, mirror = true },
      -- a chest no blade ever closed
      {
        path = "M -10 30 Q -30 28 -35 42 Q -30 52 -23 54 Q -19 60 -20 67 Q 0 74 20 67 Q 19 60 23 54 Q 30 52 35 42 Q 30 28 10 30 Q 0 36 -10 30",
        tone = "skin",
        fill = 0.5,
        edge = 1,
        light = 0.75,
      },
      {
        path = "M -20 45 Q -10 53 -1 47 M -9 57 L -2 58 M -9 63 L -2 64",
        tone = "skin",
        stroke = 0.7,
        light = 1,
        mirror = true,
      },
      { path = "M -19 67 Q 0 75 19 67", tone = "gold", stroke = 2, light = 1 },
      -- one hand on the axe, the other a fist
      { path = "M -29 38 Q -42 46 -43 58", tone = "skin", stroke = 7, taper = 4.5, light = 0.8 },
      { path = "M 29 38 Q 41 50 35 66", tone = "skin", stroke = 7, taper = 5.5, light = 0.8 },
      { path = "M 31 58 L 41 60 M -47 54 L -39 57", tone = "gold", stroke = 1.6, light = 1 },
      -- the hair and the beard, braided for war
      {
        path = "M -8 10 Q -17 18 -17 36 L -13 33 L -11 40 L -6 37 L -3 52 L 0 47 L 3 52 L 6 37 L 11 40 L 13 33 L 17 36 Q 17 18 8 10 Q 0 6 -8 10",
        tone = "hair",
        fill = 0.6,
        edge = 1,
        light = 0.85,
      },
      {
        path = "M -7 15 Q -8 24 -5 28 Q 0 25 5 28 Q 8 24 7 15 Q 0 12 -7 15",
        tone = "skin",
        fill = 0.3,
        edge = 0.7,
        light = 0.65,
      },
      { path = "M -6 18 L -1 20", tone = "hair", stroke = 0.9, light = 1, mirror = true },
      -- the crown of the first age
      {
        path = "M -10 13 L -12 2 L -7 7 L -5 -3 L 0 4 L 5 -3 L 7 7 L 12 2 L 10 13 Q 0 9 -10 13",
        tone = "gold",
        fill = 0.75,
        edge = 1,
        light = 1,
      },
    },
    eyes = { { x = -3.2, y = 21.5 }, { x = 3.2, y = 21.5 } },
  },
}
