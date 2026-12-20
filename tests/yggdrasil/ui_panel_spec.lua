local panel = require("yggdrasil.ui.panel")

describe("shared panels", function()
  it("keeps Claire's panel inside a small editor", function()
    local place = panel.geometry(30, 12, 80, 50)
    assert.is_true(place.col + place.width + 2 <= 30)
    assert.is_true(place.row + place.height + 2 <= 12)
  end)

  it("fits Malenia's decorated title and Inde's footer by cell width", function()
    local place =
      panel.captions({ width = 12 }, "✧ Malenia's anniversary", "Inde · Open letters")
    assert.is_true(vim.fn.strdisplaywidth(place.title) <= 12)
    assert.is_true(vim.fn.strdisplaywidth(place.footer) <= 12)
    assert.equal("center", place.title_pos)
  end)
end)
