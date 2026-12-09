local oklch = require("yggdrasil.themes.actions.oklch")

describe("to_lch and from_lch", function()
  it("builds Claire's red back from its own OKLCH point", function()
    local L, C, h = oklch.to_lch("#C02030")
    assert.equal("#C02030", oklch.from_lch(L, C, h))
  end)

  it("reads Malenia's gray as having no chroma", function()
    local _, chroma = oklch.to_lch("#808080")
    assert.is_true(chroma < 0.001)
  end)

  it(
    "gives back chroma until a too vivid color fits on Inde's screen, keeping its lightness",
    function()
      local color = oklch.from_lch(0.8, 0.4, 30)
      local lightness = oklch.to_lch(color)
      assert.truthy(color:match("^#%x%x%x%x%x%x$"))
      assert.is_true(math.abs(lightness - 0.8) < 0.01)
    end
  )
end)
