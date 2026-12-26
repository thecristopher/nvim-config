local actions = require("yggdrasil.title.actions")

describe("big", function()
  it("writes every letter five rows tall", function()
    assert.equal(actions.HEIGHT, #actions.big("RE"))
  end)

  it("keeps every row the same width", function()
    local rows = actions.big("RESIDENT EVIL")
    for _, row in ipairs(rows) do
      assert.equal(vim.fn.strdisplaywidth(rows[1]), vim.fn.strdisplaywidth(row))
    end
  end)

  it("reads lowercase the same as uppercase", function()
    assert.same(actions.big("ELDEN"), actions.big("elden"))
  end)

  it("leaves a gap for anything outside the alphabet", function()
    assert.same(actions.big("A A"), actions.big("A?A"))
  end)
end)

describe("shown_today", function()
  it("remembers Malenia's world already greeted her today", function()
    assert.is_true(actions.shown_today("2026-10-24 elden_ring", "2026-10-24", "elden_ring"))
  end)

  it("greets again when the franchise changed", function()
    assert.is_false(actions.shown_today("2026-10-24 elden_ring", "2026-10-24", "resident_evil"))
  end)

  it("greets again the next day", function()
    assert.is_false(actions.shown_today("2026-10-23 resident_evil", "2026-10-24", "resident_evil"))
  end)
end)

describe("hint_glow", function()
  it("breathes without ever leaving Claire in the dark", function()
    local low, high = 1, 0
    for elapsed = 0, 3000, 50 do
      local glow = actions.hint_glow(elapsed)
      low, high = math.min(low, glow), math.max(high, glow)
    end
    assert.near(0.7, low, 0.01)
    assert.near(1, high, 0.01)
  end)
end)

describe("shimmer_level", function()
  it("rests at the plain color far from the band", function()
    assert.equal(1, actions.shimmer_level(200, 0, 60))
  end)

  it("glints brightest where the band crosses", function()
    local width = 60
    local middle = actions.SHIMMER.period
      * (actions.SHIMMER.band + 30)
      / (width + actions.SHIMMER.band * 2)
    assert.equal(actions.LEVELS, actions.shimmer_level(30, middle, width))
  end)
end)

describe("drips", function()
  local bottom = actions.big("RESIDENT EVIL")[actions.HEIGHT]

  it("bleeds only from solid cells", function()
    local chars = vim.fn.split(bottom, "\\zs")
    for _, drip in ipairs(actions.drips(bottom)) do
      assert.equal("█", chars[drip.col + 1])
    end
  end)

  it("never runs deeper than the title allows", function()
    for _, drip in ipairs(actions.drips(bottom)) do
      assert.is_true(drip.depth >= 1 and drip.depth <= actions.DRIP_DEPTH)
    end
  end)
end)

describe("drip_length", function()
  it("waits for the letters to rise first", function()
    assert.equal(0, actions.drip_length(3, actions.FADE_IN))
  end)

  it("stops at its own depth", function()
    assert.equal(3, actions.drip_length(3, 60000))
  end)
end)

describe("font_for", function()
  it("writes Malenia's world in thin strokes", function()
    assert.equal(actions.THIN, actions.font_for("shimmer"))
  end)

  it("keeps Claire's drip in solid blocks", function()
    assert.equal(actions.FONT, actions.font_for("drip"))
  end)

  it("has every letter in both fonts at the same height", function()
    for letter, glyph in pairs(actions.FONT) do
      assert.equal(actions.HEIGHT, #actions.THIN[letter])
      assert.equal(actions.HEIGHT, #glyph)
    end
  end)
end)

describe("ring", function()
  it("arcs over the name, every row as wide as asked", function()
    local rows = actions.ring(4, 60)
    assert.equal(4, #rows)
    for _, row in ipairs(rows) do
      assert.equal(60, vim.fn.strdisplaywidth(row))
    end
  end)

  it("is narrowest at the top and widest at the bottom, like an arch over Inde", function()
    local spans = actions.arch(5, 60)
    assert.is_true(spans[1].right - spans[1].left < spans[5].right - spans[5].left)
  end)

  it("turns its corners round", function()
    assert.is_truthy(actions.ring(4, 60)[1]:find("╭", 1, true))
  end)
end)

describe("flicker", function()
  it("keeps the light steady most of the time", function()
    local steady = 0
    for elapsed = 0, 30000, 37 do
      steady = steady + (actions.flicker(elapsed) == 1 and 1 or 0)
    end
    assert.is_true(steady / (30000 / 37) > 0.9)
  end)

  it("stutters at the start of a failing period", function()
    assert.is_true(actions.flicker(10) < 1)
  end)
end)

describe("billing", function()
  it("tells which world of the route Claire walks into and with whom", function()
    assert.equal(
      "Elphael, with Malenia  ·  World 4 of 9",
      actions.billing("Malenia", "Elphael", { at = 4, of = 9 })
    )
  end)

  it("leaves the world to the letters over it when they already name it", function()
    assert.equal(
      "With Malenia  ·  World 4 of 9",
      actions.billing("Malenia", nil, { at = 4, of = 9 })
    )
  end)

  it("leaves the count out where there is no route", function()
    assert.equal("Elphael, with Malenia", actions.billing("Malenia", "Elphael"))
  end)

  it("names only the companion when the region has no name", function()
    assert.equal("With Claire Redfield", actions.billing("Claire Redfield", nil))
  end)

  it("names nobody when the region has no character", function()
    assert.is_nil(actions.billing(nil, "Raccoon City"))
  end)
end)

describe("particles", function()
  local opts = { glyphs = { "·", "✦" }, count = 12, direction = "up" }

  it("keeps every particle on the screen", function()
    for _, mote in ipairs(actions.particles(80, 24, 4321, opts)) do
      assert.is_true(mote.row >= 0 and mote.row < 24)
      assert.is_true(mote.col >= 0 and mote.col < 80)
    end
  end)

  it("drifts the number the world asks for", function()
    assert.equal(12, #actions.particles(80, 24, 0, opts))
  end)

  it("lifts embers up as Malenia's grace burns", function()
    local before = actions.particles(80, 24, 1000, opts)[1]
    local after = actions.particles(80, 24, 1400, opts)[1]
    assert.is_true(after.row <= before.row or after.row > 20)
  end)

  it("lets glitter fall over Inde's anniversary stage", function()
    local falling = { glyphs = { "✦" }, count = 1, direction = "down" }
    local before = actions.particles(80, 24, 1000, falling)[1]
    local after = actions.particles(80, 24, 1400, falling)[1]
    assert.is_true(after.row >= before.row or after.row < 4)
  end)

  it("draws nothing without glyphs", function()
    assert.same({}, actions.particles(80, 24, 0, { glyphs = {} }))
  end)

  it("glows between dim and bright", function()
    for _, mote in ipairs(actions.particles(80, 24, 777, opts)) do
      assert.is_true(mote.glow >= 0.35 and mote.glow <= 1)
    end
  end)
end)

describe("grime", function()
  local rows = actions.big("RESIDENT EVIL")

  it("keeps the top rows clean", function()
    local worn = actions.grime(rows)
    assert.equal(rows[1], worn[1])
    assert.equal(rows[2], worn[2])
  end)

  it("wears the bottom row down", function()
    assert.are_not.equal(rows[actions.HEIGHT], actions.grime(rows)[actions.HEIGHT])
  end)

  it("keeps every row the same width as Claire's sign", function()
    for index, row in ipairs(actions.grime(rows)) do
      assert.equal(vim.fn.strdisplaywidth(rows[index]), vim.fn.strdisplaywidth(row))
    end
  end)

  it("wears the same cells every time", function()
    assert.same(actions.grime(rows), actions.grime(rows))
  end)
end)

describe("typed", function()
  local note = "Claire, meet me at the save room"

  it("types nothing before the typewriter starts", function()
    local typed = actions.typed(note, 0)
    assert.equal("", typed)
  end)

  it("types a few letters at a time", function()
    local at = actions.TYPEWRITER.start_ms + actions.TYPEWRITER.per_char_ms * 5
    assert.equal("Clair", (actions.typed(note, at)))
  end)

  it("ends on the whole love note", function()
    assert.equal(note, (actions.typed(note, 60000)))
  end)

  it("blinks its caret", function()
    local _, on = actions.typed(note, 0)
    local _, off = actions.typed(note, actions.TYPEWRITER.caret_ms)
    assert.are_not.equal(on, off)
  end)
end)

describe("flourish", function()
  it("sets Malenia's line between two rules and gems", function()
    local line = actions.flourish("I am Malenia", "◈")
    assert.truthy(line:find("◈  I am Malenia  ◈", 1, true))
    assert.truthy(line:find("^─"))
    assert.truthy(line:find("─$"))
  end)
end)
