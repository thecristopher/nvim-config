local surface = require("yggdrasil.hud.actions.surface")

local function text(chunks)
  return table.concat(
    vim.tbl_map(function(chunk)
      return chunk[1]
    end, chunks),
    ""
  )
end

describe("fade", function()
  it("starts Malenia's rule bright and lets it die into the background", function()
    local chunks = surface.fade_rule(24, "out")
    assert.equal(surface.fade_group(1), chunks[1][2])
    assert.equal(surface.fade_group(surface.FADE_STEPS), chunks[#chunks][2])
  end)

  it("runs the other way for a rule leading into Claire's title", function()
    local chunks = surface.fade_rule(24, "in")
    assert.equal(surface.fade_group(surface.FADE_STEPS), chunks[1][2])
    assert.equal(surface.fade_group(1), chunks[#chunks][2])
  end)

  it("burns brightest in the middle of Inde's plaque and fades at both ends", function()
    local chunks = surface.fade_rule(25, "both")
    local middle = chunks[math.ceil(#chunks / 2)]
    assert.equal(surface.fade_group(1), middle[2])
    assert.equal(chunks[1][2], chunks[#chunks][2])
  end)

  it("keeps every cell of the rule, joining neighbors of one shade", function()
    local chunks = surface.fade_rule(30, "out", "━")
    assert.equal(("━"):rep(30), text(chunks))
    assert.is_true(#chunks <= surface.FADE_STEPS)
  end)

  it("draws nothing for a rule with no room", function()
    assert.same({}, surface.fade_rule(0, "out"))
  end)
end)

describe("pill", function()
  it("wraps the love letter's label in round ends", function()
    local chunks = surface.pill("Love letter", "YggHudPill", "YggHudPillEdge")
    assert.equal(surface.PILL_LEFT .. "Love letter" .. surface.PILL_RIGHT, text(chunks))
    assert.equal("YggHudPillEdge", chunks[1][2])
    assert.equal("YggHudPill", chunks[2][2])
  end)
end)

describe("label", function()
  it("leads Rennala's section with the accent bar", function()
    local chunks = surface.label("Sites of Grace", 40)
    assert.equal(surface.MARKER .. " Sites of Grace", text(chunks))
  end)

  it("pins the count to the right edge when it fits", function()
    local chunks = surface.label("Playlists", 30, "12")
    assert.equal(30, vim.api.nvim_strwidth(text(chunks)))
    assert.equal("12", chunks[#chunks][1])
  end)

  it("leaves the count out when the row is too narrow for it", function()
    local chunks = surface.label("Anniversary playlists", 22, "12")
    assert.is_falsy(text(chunks):find("12", 1, true))
  end)
end)

describe("fill", function()
  it("paints every chunk of the date card and pads it to the full width", function()
    local chunks = surface.fill({ { "Dinner with Inde", "YggHudName" } }, 30, "YggHudPanel")
    assert.equal(30, vim.api.nvim_strwidth(text(chunks)))
    for _, chunk in ipairs(chunks) do
      assert.equal("YggHudPanel", chunk.bg)
    end
  end)

  it("keeps a background a chunk already wears", function()
    local chunks = surface.fill({ { "Roses", bg = "YggHudSlotSel" } }, 10, "YggHudPanel")
    assert.equal("YggHudSlotSel", chunks[1].bg)
  end)
end)

describe("edge", function()
  it("gives a card its soft top and bottom in half cells", function()
    assert.equal("▄▄▄", surface.edge(3, "top"))
    assert.equal("▀▀▀", surface.edge(3, "bottom"))
  end)
end)

describe("groups", function()
  local p = require("yggdrasil.themes").palette()
  local groups = surface.groups(p, require("yggdrasil.themes.actions").blend)

  it("defines a look for every shade of a fading rule", function()
    for step = 1, surface.FADE_STEPS do
      assert.is_truthy(groups[surface.fade_group(step)].fg)
    end
  end)

  it("paints card edges in the color of the card they close", function()
    assert.equal(groups.YggHudCard.bg, groups.YggHudCardEdge.fg)
    assert.equal(groups.YggHudPanel.bg, groups.YggHudPanelEdge.fg)
    assert.equal(groups.YggHudGhost.bg, groups.YggHudGhostEdge.fg)
  end)

  it("lifts the cards off the background", function()
    assert.are_not.equal(p.base, groups.YggHudCard.bg)
    assert.are_not.equal(p.base, groups.YggHudGhost.bg)
  end)

  it("keeps Aelith's warm cards in the tone of her morning page", function()
    local themes = require("yggdrasil.themes.actions")
    local oklch = require("yggdrasil.themes.actions.oklch")
    local morning = { base = "#2D2015", overlay0 = "#796B62" }
    local tones = surface.tones(morning, themes.blend)
    local _, page_chroma, page_hue = oklch.to_lch(morning.base)
    local _, card_chroma, card_hue = oklch.to_lch(tones.card)
    assert.is_true(math.abs(card_hue - page_hue) < 5)
    assert.is_true(math.abs(card_chroma - page_chroma) < 0.01)
  end)
end)
