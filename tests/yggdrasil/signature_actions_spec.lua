local actions = require("yggdrasil.signature.actions")
local themes = require("yggdrasil.themes.actions")

describe("signature", function()
  local lipstick = { color = "#E0457B" }
  local page = "#110A0C"

  it("keeps Inde's lipstick reading on Malenia's dark page", function()
    local color = actions.color(lipstick, page)
    assert.is_true(themes.contrast(color, page) >= themes.ACCENT_CONTRAST)
  end)

  it("keeps the lipstick's own hue whatever role Claire plays", function()
    local worn = actions.color(lipstick, page)
    assert.is_true(themes.hue_distance(lipstick.color, worn) < 20)
  end)

  it("writes the name in italics and the marks in bold", function()
    local groups = actions.groups(lipstick, page)
    assert.is_true(groups.YggSignature.italic)
    assert.is_true(groups.YggSignatureMark.bold)
    assert.equal(groups.YggSignature.fg, groups.YggSignatureMark.fg)
  end)
end)
