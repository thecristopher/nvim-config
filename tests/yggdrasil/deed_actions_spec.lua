local actions = require("yggdrasil.deed.actions")

describe("kind", function()
  it("trusts the kind the draft named for Claire's fix", function()
    assert.equal("fix", actions.kind("Fix", "feature/date-night"))
  end)

  it("falls back to the branch prefix when the draft named none", function()
    assert.equal("fix", actions.kind(nil, "hotfix/anniversary-playlist"))
    assert.equal("release", actions.kind(nil, "release/2026-12"))
    assert.equal("polish", actions.kind(nil, "refactor/love-letters"))
  end)

  it("ignores a kind it does not know", function()
    assert.equal("fix", actions.kind("romance", "bugfix/malenia-letter"))
  end)

  it("calls anything else a feature", function()
    assert.equal("feature", actions.kind(nil, "inde-surprise"))
  end)
end)

describe("shortstat", function()
  it("reads files, insertions and deletions", function()
    local stat = actions.shortstat(" 3 files changed, 120 insertions(+), 8 deletions(-)")
    assert.same({ files = 3, added = 120, removed = 8 }, stat)
  end)

  it("reads a change that only adds, in the singular", function()
    local stat = actions.shortstat(" 1 file changed, 1 insertion(+)")
    assert.same({ files = 1, added = 1, removed = 0 }, stat)
  end)

  it("reads nothing from an empty answer", function()
    assert.same({ files = 0, added = 0, removed = 0 }, actions.shortstat(nil))
  end)
end)

describe("size", function()
  it("calls a love note small", function()
    assert.equal("small", actions.size({ added = 10, removed = 2 }))
  end)

  it("calls a few hundred lines large", function()
    assert.equal("large", actions.size({ added = 250, removed = 80 }))
  end)

  it("calls a thousand lines epic", function()
    assert.equal("epic", actions.size({ added = 900, removed = 100 }))
  end)
end)

describe("moment", function()
  it("names the celebration of each kind", function()
    assert.equal("shipped_fix", actions.moment("fix"))
    assert.same(
      { "shipped_fix", "shipped_feature", "shipped_release", "shipped_polish" },
      actions.moments()
    )
  end)
end)

describe("banner", function()
  it("gives a release the great banner whatever its size", function()
    assert.equal("great", actions.banner("release", "small"))
  end)

  it("gives a large fix the great banner", function()
    assert.equal("great", actions.banner("fix", "large"))
  end)

  it("fells a small feature quietly", function()
    assert.equal("felled", actions.banner("feature", "medium"))
  end)
end)
