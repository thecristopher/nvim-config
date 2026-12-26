local actions = require("yggdrasil.runes.actions")

local function held(amount, bloodstain)
  return { held = amount, bloodstain = bloodstain or 0 }
end

describe("format", function()
  it("groups Radahn's bounty by thousands", function()
    assert.equal("1,234,567", actions.format(1234567))
  end)

  it("leaves small amounts alone", function()
    assert.equal("800", actions.format(800))
  end)

  it("never leads with a comma", function()
    assert.equal("123,456", actions.format(123456))
  end)
end)

describe("gain_for_edits", function()
  it("pays out for every edit since the last save", function()
    assert.equal(4 * actions.RUNES_PER_EDIT, actions.gain_for_edits(4))
  end)

  it("pays nothing when nothing changed", function()
    assert.equal(0, actions.gain_for_edits(nil))
  end)
end)

describe("roll", function()
  it("starts at the old total", function()
    assert.equal(100, actions.roll(100, 900, 0))
  end)

  it("lands on the new total", function()
    assert.equal(900, actions.roll(100, 900, 1))
  end)
end)

describe("after_banner", function()
  it("drops every rune as a bloodstain on YOU DIED", function()
    assert.same(held(0, 5000), actions.after_banner(held(5000), "died"))
  end)

  it("loses the older bloodstain when Malenia kills you twice", function()
    assert.same(held(0, 200), actions.after_banner(held(200, 5000), "died"))
  end)

  it("reclaims the bloodstain and pays the bounty when an enemy falls", function()
    assert.same(held(5800 + 100, 0), actions.after_banner(held(100, 5000), "felled"))
  end)

  it("ignores banners that carry no bounty", function()
    assert.same(held(100, 50), actions.after_banner(held(100, 50), "region"))
  end)
end)

describe("persistence", function()
  it("carries Claire's old purse over while the new file is empty", function()
    local function old()
      return "42 7"
    end
    assert.same(held(42, 7), actions.tally({}, old))
    assert.same(held(50, 0), actions.tally(held(50, 0), old))
  end)

  it("starts a fresh Tarnished with nothing when the file is garbage", function()
    assert.same(held(0, 0), actions.decode("wesker was here"))
  end)
end)

describe("crossed", function()
  it("calls the merchant when Ada's purse passes ten thousand", function()
    assert.is_true(actions.crossed(9800, 10200))
  end)

  it("stays quiet for a gain inside the same ten thousand", function()
    assert.is_false(actions.crossed(10200, 19900))
  end)

  it("honors a custom step", function()
    assert.is_true(actions.crossed(90, 110, 100))
  end)
end)

describe("merchant_due", function()
  it("brings the merchant when Claire's purse passes ten thousand", function()
    assert.is_true(actions.merchant_due(9800, 10200, nil))
  end)

  it("keeps him away from Inde's commit even across ten thousand", function()
    assert.is_false(actions.merchant_due(9800, 10200, false))
  end)

  it("stays quiet for a gain inside the same ten thousand", function()
    assert.is_false(actions.merchant_due(10200, 10900, nil))
  end)
end)

describe("spend", function()
  it("pays for Claire's hint out of the purse", function()
    assert.same({ held = 70, bloodstain = 5 }, actions.spend({ held = 100, bloodstain = 5 }, 30))
  end)

  it("never leaves Inde owing runes", function()
    assert.same({ held = 0, bloodstain = 0 }, actions.spend({ held = 2, bloodstain = 0 }, 30))
  end)
end)
