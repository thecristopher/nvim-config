local actions = require("yggdrasil.neovide.actions")

local terminal = {
  ghostty = { ["font-family"] = "MonaspiceXe Nerd Font Mono", ["font-size"] = 16 },
  neovide = { vfx = "pixiedust", particle_lifetime = 1.6, opacity = 0.94 },
}

describe("guifont", function()
  it("asks Neovide for Malenia's font at its Ghostty size", function()
    assert.equal("MonaspiceXe_Nerd_Font_Mono:h16", actions.guifont(terminal))
  end)

  it("leaves the font alone when the skin names none", function()
    assert.is_nil(actions.guifont({}))
  end)
end)

describe("settings", function()
  it("sends golden pixiedust from Malenia's cursor", function()
    local settings = actions.settings(terminal, false)
    assert.equal("pixiedust", settings.neovide_cursor_vfx_mode)
    assert.equal(1.6, settings.neovide_cursor_vfx_particle_lifetime)
  end)

  it("blurs the desktop behind Inde's see through window", function()
    assert.is_true(actions.settings(terminal, false).neovide_window_blurred)
  end)

  it("stills every Neovide animation while Claire stills motion", function()
    local settings = actions.settings(terminal, true)
    assert.equal("", settings.neovide_cursor_vfx_mode)
    assert.equal(0, settings.neovide_scroll_animation_length)
    assert.equal(0, settings.neovide_cursor_animation_length)
  end)

  it("keeps a skin without a neovide table plain", function()
    assert.equal("", actions.settings({}, false).neovide_cursor_vfx_mode)
  end)
end)
