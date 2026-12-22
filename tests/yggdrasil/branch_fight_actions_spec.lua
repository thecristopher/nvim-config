local actions = require("yggdrasil.branch_fight.actions")

describe("kind", function()
  it("calls a boss for Claire's feature branch", function()
    assert.equal("feature", actions.kind("feature/SPLT-12-love-notes"))
  end)

  it("calls one for bugfix, hotfix and dev branches too", function()
    assert.equal("bugfix", actions.kind("bugfix/anniversary-date"))
    assert.equal("hotfix", actions.kind("hotfix/playlist-crash"))
    assert.equal("dev", actions.kind("dev/malenia-dates"))
    assert.equal("develop", actions.kind("develop/inde-letters"))
  end)

  it("leaves main, docs branches and detached heads alone", function()
    assert.is_nil(actions.kind("main"))
    assert.is_nil(actions.kind("docs/readme-for-inde"))
    assert.is_nil(actions.kind("develop"))
    assert.is_nil(actions.kind(nil))
  end)
end)

describe("is_fresh", function()
  it("sees a branch with no upstream and no commits of its own as just created", function()
    assert.is_true(actions.is_fresh({ upstream = false, unpushed = 0 }))
  end)

  it("sees an older branch with local commits as already underway", function()
    assert.is_false(actions.is_fresh({ upstream = false, unpushed = 2 }))
  end)

  it("sees a pushed branch as already underway", function()
    assert.is_false(actions.is_fresh({ upstream = true, unpushed = 0 }))
  end)
end)

describe("reached", function()
  it("counts Inde's first local commit", function()
    assert.same(
      { committed = true, pushed = false },
      actions.reached({ upstream = false, unpushed = 1 })
    )
  end)

  it("counts a pushed branch as committed too", function()
    assert.same(
      { committed = true, pushed = true },
      actions.reached({ upstream = true, unpushed = 0 })
    )
  end)
end)

describe("advance", function()
  it("adds the push to the commit already landed", function()
    local done = actions.advance({ committed = true }, { committed = true, pushed = true })
    assert.same({ committed = true, pushed = true }, done)
  end)

  it("never takes a step back when the facts forget it", function()
    local done = actions.advance({ committed = true, pushed = true }, { committed = false })
    assert.same({ committed = true, pushed = true }, done)
  end)
end)

describe("left", function()
  it("owes every step on a brand new branch", function()
    assert.equal(#actions.STEPS, actions.left({}))
  end)

  it("owes only the PR once Malenia pushed", function()
    assert.equal(1, actions.left({ committed = true, pushed = true }))
  end)

  it("owes nothing once the PR is open", function()
    assert.equal(0, actions.left({ committed = true, pushed = true, pr_opened = true }))
  end)
end)

describe("health", function()
  it(
    "drops with every commit of Claire's, each time a little less, and never to nothing",
    function()
      local fight, before, bite = { done = {} }, 1, 1
      for _ = 1, 40 do
        fight = actions.strike(fight, "hook")
        local left = actions.health(fight)
        assert.is_true(left < before and before - left < bite)
        assert.is_true(left > actions.BREATH)
        before, bite = left, before - left
      end
    end
  )

  it("remembers the last cracks and all of the damage", function()
    local fight, standing = { done = {} }, 1
    for _ = 1, actions.MOST_BLOWS + 3 do
      fight = actions.strike(fight, "heavy")
      standing = standing * (1 - actions.BITES.heavy)
    end
    assert.equal(actions.MOST_BLOWS, #fight.blows)
    local expected = actions.BREATH + (1 - actions.BREATH) * standing
    assert.is_true(math.abs(expected - actions.health(fight)) < 1e-9)
  end)

  it("leaves the last breath to Inde's PR", function()
    assert.equal(
      0,
      actions.health({ done = { committed = true, pushed = true, pr_opened = true } })
    )
  end)

  it("knows of one commit in a fight from before they were counted", function()
    assert.same({ "hook" }, actions.blows({ done = { committed = true } }))
    assert.same({}, actions.blows({ done = {} }))
  end)
end)

describe("key", function()
  it("keeps the same branch in two repos as two fights", function()
    assert.are_not.equal(
      actions.key("/code/terrasave", "feature/dates"),
      actions.key("/code/haligtree", "feature/dates")
    )
  end)
end)

describe("name", function()
  it("puts the region's boss before the branch it guards", function()
    assert.equal(
      "Malenia, Blade of Miquella  ·  feature/love-notes",
      actions.name("Malenia, Blade of Miquella", "feature/love-notes")
    )
  end)
end)

describe("merge", function()
  local commit = { boss = "Margit", branch = "feature/love-notes", from = 3, to = 2 }
  local push = { boss = "Margit", branch = "feature/love-notes", from = 2, to = 1 }

  it("drops the bar from where Inde last saw it", function()
    local due = actions.merge(commit, push)
    assert.same({ 3, 1 }, { due.from, due.to })
  end)

  it("forgets the moment of a branch she left", function()
    local other = { boss = "Morgott", branch = "bugfix/dates", from = 3, to = 3 }
    assert.same(other, actions.merge(commit, other))
  end)

  it("keeps a moment with nothing before it", function()
    assert.same(push, actions.merge(nil, push))
  end)
end)

describe("prune", function()
  it("keeps a fight Claire touched last week", function()
    local kept = actions.prune({ a = { day = "2026-11-20" } }, "2026-11-30")
    assert.is_not_nil(kept.a)
  end)

  it("forgets a branch abandoned for months", function()
    local kept = actions.prune({ a = { day = "2026-01-02" } }, "2026-11-30")
    assert.is_nil(kept.a)
  end)

  it("forgets an entry with no day at all", function()
    assert.is_nil(actions.prune({ a = {} }, "2026-11-30").a)
  end)
end)
