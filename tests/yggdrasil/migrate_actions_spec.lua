local actions = require("yggdrasil.migrate.actions")

describe("renamed", function()
  it("gives Malenia's state files their new names", function()
    assert.equal("yggdrasil_bestiary.json", actions.renamed("eldentree_bestiary.json"))
    assert.equal("yggdrasil", actions.renamed("eldentree"))
    assert.equal("Yggdrasil", actions.renamed("Eldentree"))
  end)

  it("leaves Claire's own files alone", function()
    assert.is_nil(actions.renamed("terrasave.json"))
    assert.is_nil(actions.renamed("eldentreehouse"))
  end)
end)

describe("moves", function()
  it("merges into a name Inde already has and renames the rest", function()
    local moves = actions.moves({
      "eldentree_zones.json",
      "yggdrasil_zones.json",
      "eldentree_desk",
      "sessions",
    })
    assert.same({
      { from = "eldentree_zones.json", to = "yggdrasil_zones.json", merge = true },
      { from = "eldentree_desk", to = "yggdrasil_desk", merge = false },
    }, moves)
  end)
end)

describe("missing", function()
  it("moves only the turns Claire's new folder lacks", function()
    assert.same({ "turn_b" }, actions.missing({ "turn_a", "turn_b" }, { "turn_a", "permission" }))
  end)
end)

describe("globals", function()
  it("reads Claire's old switches under the new names", function()
    local g = { eldentree_sound = false, eldentree_drift = false, yggdrasil_drift = true }
    local values = actions.globals({ "eldentree_sound", "eldentree_drift" }, function(name)
      return g[name]
    end)
    assert.same({ yggdrasil_sound = false }, values)
  end)
end)

describe("rewrite", function()
  it("points Malenia's Ghostty include at the new file", function()
    local text = "font-size = 14\nconfig-file = ?~/.config/ghostty/eldentree\n"
    assert.equal(
      "font-size = 14\nconfig-file = ?~/.config/ghostty/yggdrasil\n",
      actions.rewrite(text, actions.GHOSTTY)
    )
  end)

  it("answers nil when Inde's config never named Eldentree", function()
    assert.is_nil(actions.rewrite('{ "theme": "dark" }', actions.CLAUDE))
  end)
end)

describe("recast", function()
  it("hands Aelith what she earned under her old name", function()
    local state = {
      previous = "Triss",
      roles = { Triss = { commits = 7 }, Shadowheart = { commits = 2 } },
    }
    assert.same({
      previous = "Aelith",
      roles = { Aelith = { commits = 7 }, Shadowheart = { commits = 2 } },
    }, actions.recast(state))
  end)

  it("moves the Shadowfell's keys whole, stage and all", function()
    assert.same(
      {
        ["elizabeth/shadowfell/turned"] = 1,
        ["elizabeth/shadowfell"] = { role = "elizabeth/shadowfell" },
      },
      actions.recast({
        ["elizabeth/moonrise_towers/turned"] = 1,
        ["elizabeth/moonrise_towers"] = { role = "elizabeth/moonrise_towers" },
      })
    )
  end)

  it("keeps the longer story when both names hold one", function()
    local roles = { Triss = { commits = 7 }, Aelith = { commits = 1 } }
    assert.same({ Aelith = { commits = 7 } }, actions.recast(roles))
  end)

  it("renames inside a line only when it is said out loud", function()
    assert.equal("Triss, hit it", actions.recast("Triss, hit it"))
    assert.equal("Aelith, hit it", actions.recast("Triss, hit it", true))
  end)

  it("keeps the date of the saved region", function()
    assert.equal("2026-12-21 shadowfell", actions.recast_region("2026-12-21 moonrise_towers"))
    assert.equal("2026-12-21 limgrave", actions.recast_region("2026-12-21 limgrave"))
  end)
end)
