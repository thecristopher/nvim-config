local actions = require("yggdrasil.lightmeter.actions")

local function needle_of(pieces)
  for index, piece in ipairs(pieces) do
    if piece[2] == "needle" then
      return index
    end
  end
  return nil
end

describe("condition", function()
  it("reads Claire's clean buffer as the right exposure", function()
    assert.equal("fine", actions.condition(0, 0))
  end)

  it("reads Malenia's errors as a blown shot", function()
    assert.equal("danger", actions.condition(5, 0))
  end)
end)

describe("needle", function()
  it("rests on zero while Inde's buffer is clean, however long it sways", function()
    for elapsed = 0, 4800, 100 do
      assert.equal(0, actions.needle(elapsed, "fine"))
    end
  end)

  it("sways a stop over while Leon's warnings come in", function()
    local seen = {}
    for elapsed = 0, 1600, 50 do
      seen[actions.needle(elapsed, "caution")] = true
    end
    assert.is_true(seen[1] and seen[2])
    assert.is_nil(seen[-1])
  end)

  it("pins to the top of the scale when the shot is blown", function()
    assert.equal(actions.STOPS, actions.needle(1234, "danger"))
  end)
end)

describe("lit", function()
  it("keeps the needle steady while Claire's buffer is fine", function()
    assert.is_true(actions.lit(0, "fine"))
    assert.is_true(actions.lit(999, "fine"))
  end)

  it("blinks the needle like a viewfinder warning when Malenia's shot is blown", function()
    local blink = actions.READINGS.danger.blink
    assert.is_true(actions.lit(0, "danger"))
    assert.is_false(actions.lit(blink, "danger"))
  end)
end)

describe("scale", function()
  it("draws both ends and every stop between them", function()
    assert.equal(2 * actions.STOPS + 3, #actions.scale(0, true))
  end)

  it("puts the needle over zero for Inde's clean shot", function()
    assert.equal(actions.STOPS + 2, needle_of(actions.scale(0, true)))
  end)

  it("hides the needle while it blinks off and shows zero again", function()
    local pieces = actions.scale(0, false)
    assert.is_nil(needle_of(pieces))
    assert.equal("zero", pieces[actions.STOPS + 2][2])
  end)
end)

describe("kissed", function()
  it("signs Claire's save with a kiss right away", function()
    assert.is_true(actions.kissed(1000, 900))
  end)

  it("lets the kiss fade once the moment is gone", function()
    assert.is_false(actions.kissed(900 + actions.KISS_MS, 900))
  end)

  it("shows no kiss before Malenia saved anything", function()
    assert.is_false(actions.kissed(1000, nil))
  end)
end)
