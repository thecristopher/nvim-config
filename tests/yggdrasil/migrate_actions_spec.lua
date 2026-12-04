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
