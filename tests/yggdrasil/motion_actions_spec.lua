local actions = require("yggdrasil.motion.actions")

describe("progress", function()
  it("starts at zero", function()
    assert.equal(0, actions.progress(0, 400))
  end)

  it("never overshoots when a timer ticks late", function()
    assert.equal(1, actions.progress(900, 400))
  end)

  it("finishes instantly when there is no duration", function()
    assert.equal(1, actions.progress(0, 0))
  end)
end)

describe("ease", function()
  it("pins every curve to zero and one at the ends", function()
    for name in pairs(actions.easings) do
      assert.near(0, actions.ease(name, 0), 0.001, name)
      assert.near(1, actions.ease(name, 1), 0.001, name)
    end
  end)

  it("rushes out of the gate with out_cubic", function()
    assert.is_true(actions.ease("out_cubic", 0.25) > 0.25)
  end)

  it("falls back to linear for an unknown curve", function()
    assert.equal(0.5, actions.ease("radahn_meteor", 0.5))
  end)
end)

describe("mix", function()
  it("stays at the start color at zero", function()
    assert.equal(0xC9A84C, actions.mix(0xC9A84C, 0x000000, 0))
  end)

  it("lands on the end color at one", function()
    assert.equal(0xC42B3B, actions.mix(0xC9A84C, 0xC42B3B, 1))
  end)

  it("meets in the middle at one half", function()
    assert.equal(0x808080, actions.mix(0x000000, 0xFFFFFF, 0.5))
  end)
end)

describe("mix_hl", function()
  it("blends colors and keeps the target's other attributes", function()
    local mixed = actions.mix_hl({ fg = 0x000000 }, { fg = 0xFFFFFF, bold = true }, 0.5)
    assert.same({ fg = 0x808080, bold = true }, mixed)
  end)

  it("snaps straight to a link", function()
    assert.same({ link = "Comment" }, actions.mix_hl({ fg = 0x000000 }, { link = "Comment" }, 0.1))
  end)
end)

describe("changed_groups", function()
  it("lists only groups whose colors move", function()
    local before = { Melina = { fg = 1 }, Margit = { fg = 2 }, Morgott = { link = "Margit" } }
    local after = { Melina = { fg = 9 }, Margit = { fg = 2 }, Morgott = { link = "Margit" } }
    assert.same({ "Melina" }, actions.changed_groups(before, after))
  end)
end)

describe("hex conversion", function()
  it("round trips Leyndell gold", function()
    assert.equal("#C9A84C", actions.to_hex(actions.to_int("#C9A84C")))
  end)
end)

describe("next_beat", function()
  it("puts Claire's 50 ms heartbeat and Malenia's 100 ms breath on the same frame", function()
    assert.equal(200, actions.next_beat(170, 0, 50))
    assert.equal(200, actions.next_beat(170, 0, 100))
  end)

  it("never returns the beat that is happening right now", function()
    assert.equal(150, actions.next_beat(100, 0, 50))
  end)

  it("counts from the clock's epoch, not from zero", function()
    assert.equal(1060, actions.next_beat(1000, 1000, 60))
  end)

  it("treats a zero interval as one millisecond so it never loops in place", function()
    assert.equal(11, actions.next_beat(10, 0, 0))
  end)
end)

describe("awake", function()
  it("always finishes the fade Claire started for Inde", function()
    assert.is_true(actions.awake({}, false, false))
  end)

  it("lets Malenia's ambient loop sleep while the terminal is out of focus", function()
    assert.is_false(actions.awake({ ambient = true }, false, true))
  end)

  it("keeps the rest drawing for Inde while Chrome is in front", function()
    assert.is_true(actions.awake({ ambient = true, unfocused = true }, false, true))
  end)

  it("stills even the rest once motion is turned off", function()
    assert.is_false(actions.awake({ ambient = true, unfocused = true }, false, false))
  end)
end)

describe("sleep_for", function()
  it("sleeps until the earliest date Inde has planned", function()
    assert.equal(16, actions.sleep_for({ 140, 116, 200 }, 100))
  end)

  it("wakes right away when a frame is already late", function()
    assert.equal(0, actions.sleep_for({ 80 }, 100))
  end)

  it("has nothing to wait for when nobody subscribed", function()
    assert.is_nil(actions.sleep_for({}, 100))
  end)
end)

describe("paced", function()
  it("keeps the length when Claire chose no pace", function()
    assert.equal(320, actions.paced(320, nil))
  end)

  it("quickens every tween at Malenia's pace", function()
    assert.equal(160, actions.paced(320, 0.5))
  end)

  it("never slows a tween down, since its float closes on its own timer", function()
    assert.equal(320, actions.paced(320, 2))
  end)

  it("never quickens past a quarter of the length", function()
    assert.equal(80, actions.paced(320, 0.01))
  end)
end)

describe("a tween's clock", function()
  local advance = require("yggdrasil.motion.actions").advance

  it("follows the clock for Claire's quick fades", function()
    assert.equal(950, advance(50, 900))
  end)

  it("pauses Malenia's journey while the editor is busy", function()
    assert.equal(150, advance(50, 900, 100))
    assert.equal(83, advance(50, 33, 100))
  end)
end)
