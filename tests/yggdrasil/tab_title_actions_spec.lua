local actions = require("yggdrasil.tab_title.actions")

describe("title", function()
  it("names Claire's tab after the repo and its branch", function()
    assert.equal(
      "terrasave  feature/anniversary-notes",
      actions.title(
        "/Users/claire/terrasave",
        "feature/anniversary-notes",
        "/Users/claire/terrasave/src"
      )
    )
  end)

  it("keeps the repo alone while Malenia's HEAD is detached", function()
    assert.equal(
      "haligtree",
      actions.title("/Users/malenia/haligtree", nil, "/Users/malenia/haligtree")
    )
  end)

  it("names the folder Inde opened outside any repo", function()
    assert.equal("playlists", actions.title(nil, nil, "/Users/inde/playlists"))
  end)

  it("keeps the root folder readable", function()
    assert.equal("/", actions.title(nil, nil, "/"))
  end)
end)

describe("escape", function()
  it("doubles the percent in Leon's branch so the title shows it", function()
    assert.equal("raccoon  fix/100%%-uptime", actions.escape("raccoon  fix/100%-uptime"))
  end)
end)
