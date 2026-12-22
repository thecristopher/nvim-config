local universe = require("yggdrasil.franchise.universe")
local lore = require("yggdrasil.franchise.lore.elizabeth")

describe("Atlas worlds", function()
  it("shares an IP without leaking regional overrides", function()
    local areas = {}
    for _, region in ipairs(lore.regions) do
      assert.is_truthy(lore.universes[region.universe])
      areas[region.name] = universe.resolve(lore, region)
    end
    assert.equal("The Camp", areas.shadowfell.home)
    assert.equal("Site of Grace", areas.limgrave.home)
    assert.equal("The Citadel", areas.limbo.home)
    assert.equal("Westview", areas.westview.home)
    assert.equal(areas.limbo.projects, areas.westview.projects)
    assert.equal("Home", universe.resolve({}, {}).home)
  end)
  it("recalls a verified recovery only for a different companion", function()
    local memory = { hero = "Aelith", ticket = "DEV-123", failures = 3 }
    local overview = require("yggdrasil.campaign.overview")
    assert.is_nil(overview.reaction(memory, "Aelith"))
    local line = assert(overview.reaction(memory, "Magik"))
    assert.is_truthy(line:find("DEV-123", 1, true))
    assert.is_truthy(line:find("3 lost", 1, true))
    assert.is_truthy(line:find("Aelith", 1, true))
  end)
end)

describe("the route through the worlds", function()
  local route = universe.route(lore)

  it("walks Limgrave, the Shadowfell and Limbo, a week each", function()
    local walked = {}
    for week = 2973, 2976 do
      walked[#walked + 1] = universe.of_the_week(lore, week)
    end
    assert.same({ "limgrave", "shadowfell", "limbo", "limgrave" }, walked)
    assert.equal(3, #route)
  end)

  it("keeps the sealed worlds dark on the tree", function()
    assert.same(
      { [1] = true, [2] = true, [3] = true, [6] = true, [7] = true, [9] = true },
      universe.sealed(lore)
    )
  end)

  it("keeps Malenia's Haligtree sealed while Limgrave shares its world", function()
    assert.is_false(universe.open(lore, { universe = "elden_ring", sealed = true }))
    assert.is_true(universe.open(lore, { universe = "elden_ring" }))
    assert.is_false(universe.open(lore, { universe = "resident_evil" }))
  end)

  it("knows where Inde stands on the route and where her world hangs", function()
    assert.same(
      { at = 1, of = 3, order = 4, title = "Elden Ring" },
      universe.stop(lore, { universe = "elden_ring" })
    )
    assert.is_nil(universe.stop(lore, { universe = "resident_evil" }))
  end)

  it("alternates two regions of a world, one per lap", function()
    local castle = {
      universes = { haligtree = { order = 1 }, terrasave = { order = 2 } },
      regions = {
        { name = "elphael", universe = "haligtree" },
        { name = "office", universe = "terrasave" },
        { name = "roots", universe = "haligtree" },
      },
    }
    local walked = {}
    for week = universe.START, universe.START + 3 do
      walked[#walked + 1] = universe.of_the_week(castle, week)
    end
    assert.same({ "elphael", "office", "roots", "office" }, walked)
  end)

  it("fills the bestiary only with foes of the open worlds", function()
    assert.same(
      { "Margit" },
      universe.enemies({
        limgrave = { order = 1, enemies = { "Margit" } },
        raccoon_city = { order = 2, sealed = true, enemies = { "Nemesis" } },
      })
    )
  end)

  it("leaves a franchise without a route to its own turns", function()
    assert.is_nil(universe.of_the_week({ regions = { { name = "haligtree" } } }, 2973))
    assert.is_nil(universe.stop({}, {}))
  end)
end)

describe("a world's own mechanics", function()
  local themes = require("yggdrasil.themes")
  local franchise = require("yggdrasil.franchise")
  local kept = { themes.current, franchise.current }
  after_each(function()
    themes.current, franchise.current = kept[1], kept[2]
  end)

  local function in_world(name)
    rawset(franchise, "current", function()
      return lore
    end)
    rawset(themes, "current", function()
      return { universe = name }
    end)
  end

  it("brings Jill her door, her ECG and Nemesis walking after her", function()
    in_world("resident_evil")
    assert.equal("door", franchise.mechanic("travel"))
    assert.equal("ecg", franchise.mechanic("status"))
    assert.equal("stalker", franchise.mechanic("boss"))
  end)

  it("keeps the journey's own where a world brings none", function()
    in_world("elden_ring")
    assert.equal("fog", franchise.mechanic("travel"))
    assert.equal(lore.mechanics.boss, franchise.mechanic("boss"))
    in_world("marvel")
    assert.equal("portal", franchise.mechanic("travel"))
  end)
end)

describe("every world's pickers", function()
  it("ask for a layout that exists, so Claire can search from any of them", function()
    local known = { grace = true, inventory = true, default = true, vertical = true }
    for _, region in ipairs(lore.regions) do
      local surface = (region.presentation or {}).surface or {}
      assert.is_true(surface.picker == nil or known[surface.picker], region.name)
    end
  end)
end)
