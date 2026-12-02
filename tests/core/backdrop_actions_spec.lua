local actions = require("core.backdrop.actions")

local palette = {}
for _, slot in ipairs({ "base", "crust", "yellow", "red", "pink", "mauve", "rosewater", "subtext0" }) do
  palette[slot] = "#112233"
end

describe("svg", function()
  for _, franchise in ipairs({ "elden_ring", "resident_evil", "elizabeth" }) do
    it(("paints a whole scene for %s, as Malenia would frame it"):format(franchise), function()
      local svg = actions.svg(franchise, palette)
      assert.truthy(svg:match("^<svg "))
      assert.truthy(svg:match("</svg>$"))
    end)
  end

  it("paints the same scene twice for the same palette", function()
    assert.equal(actions.svg("elizabeth", palette), actions.svg("elizabeth", palette))
  end)

  it("paints with the region's colors, never ones of its own", function()
    local svg = actions.svg("resident_evil", palette)
    for color in svg:gmatch("#%x%x%x%x%x%x") do
      assert.equal("#112233", color)
    end
  end)

  it("has no scene for a franchise Claire made up", function()
    assert.is_nil(actions.svg("raccoon_dating_sim", palette))
  end)
end)

describe("file_name", function()
  it("names the file after the franchise and Inde's region", function()
    assert.truthy(
      actions
        .file_name("elden_ring", "Leyndell, Royal Capital", "<svg/>")
        :match("^elden_ring_leyndell_royal_capital_%x+%.png$")
    )
  end)

  it("renders a new file when the palette changes", function()
    assert.are_not.equal(
      actions.file_name("elizabeth", "Stage", "<svg a/>"),
      actions.file_name("elizabeth", "Stage", "<svg b/>")
    )
  end)
end)
