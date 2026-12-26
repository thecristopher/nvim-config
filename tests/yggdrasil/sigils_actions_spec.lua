local actions = require("yggdrasil.sigils.actions")

describe("char", function()
  it("finds the grace at the first codepoint of the font", function()
    assert.equal(vim.fn.nr2char(actions.FIRST), actions.char("grace"))
  end)

  it("finds Elizabeth's heart where the font draws it", function()
    assert.equal(vim.fn.nr2char(actions.FIRST + 6), actions.char("heart"))
  end)

  it("draws nothing for a sigil Wesker made up", function()
    assert.is_nil(actions.char("uroboros"))
  end)
end)

describe("codepoint_map", function()
  it("maps the font's whole range for Ghostty", function()
    assert.equal("U+10E000-U+10E0FF=Yggdrasil Sigils", actions.codepoint_map())
  end)
end)

describe("wear", function()
  it("trades Malenia's grace glyph everywhere the skin uses it", function()
    local skin = {
      icons = { info = "󰫢" },
      glyphs = { prompt = "󰫢 " },
      cmdline = { icon = "󰫢", search = "◎" },
      sigils = { ["󰫢"] = "grace" },
    }
    actions.wear(skin, skin.sigils)
    local grace = actions.char("grace")
    assert.equal(grace, skin.icons.info)
    assert.equal(grace .. " ", skin.glyphs.prompt)
    assert.equal(grace, skin.cmdline.icon)
    assert.equal("◎", skin.cmdline.search)
  end)

  it("keeps its own list of trades readable for the next switch", function()
    local skin = { sigils = { ["󰋑"] = "heart" } }
    actions.wear(skin, skin.sigils)
    assert.equal("heart", skin.sigils["󰋑"])
  end)

  it("leaves a glyph alone when Claire names a sigil the font lacks", function()
    local skin = { icons = { info = "󰼭" } }
    actions.wear(skin, { ["󰼭"] = "nemesis" })
    assert.equal("󰼭", skin.icons.info)
  end)
end)

describe("NAMES", function()
  it("lists every sigil scripts/sigils.py draws, in its order", function()
    local script =
      table.concat(vim.fn.readfile(require("yggdrasil.utils").root() .. "/scripts/sigils.py"), "\n")
    local drawn = {}
    for name in script:gmatch('%(%s*"([%w_]+)",') do
      drawn[#drawn + 1] = name
    end
    assert.same(actions.NAMES, drawn)
  end)
end)

describe("font_folders", function()
  it("keeps Claire's Mac on the two macOS folders", function()
    assert.same(
      { "/Users/claire/Library/Fonts", "/Library/Fonts" },
      actions.font_folders("mac", { HOME = "/Users/claire" })
    )
  end)

  it("starts with Malenia's own folder on WSL, then the system ones", function()
    assert.same({
      "/home/malenia/.local/share/fonts",
      "/home/malenia/.fonts",
      "/usr/local/share/fonts",
      "/usr/share/fonts",
    }, actions.font_folders("wsl", { HOME = "/home/malenia" }))
  end)

  it("follows XDG_DATA_HOME when Inde moved it", function()
    local folders = actions.font_folders("linux", { HOME = "/home/inde", XDG_DATA_HOME = "/data" })
    assert.equal("/data/fonts", folders[1])
  end)

  it("looks nowhere on native Windows", function()
    assert.same({}, actions.font_folders("windows", {}))
  end)
end)
