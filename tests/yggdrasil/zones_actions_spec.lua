local actions = require("yggdrasil.zones.actions")

local ROOT = "/realms/haligtree"

describe("zone_key", function()
  it("names Malenia's folder by its first two levels", function()
    assert.equal("lua/yggdrasil", actions.zone_key(ROOT .. "/lua/yggdrasil/rot/bloom.lua", ROOT))
  end)

  it("keeps a single level folder as it is", function()
    assert.equal("docs", actions.zone_key(ROOT .. "/docs/love_letter.md", ROOT))
  end)

  it("has no zone for files at the root", function()
    assert.is_nil(actions.zone_key(ROOT .. "/README.md", ROOT))
  end)

  it("has no zone outside the repo, or without one", function()
    assert.is_nil(actions.zone_key("/elsewhere/notes.md", ROOT))
    assert.is_nil(actions.zone_key(ROOT .. "/lua/x.lua", nil))
  end)

  it("does not mistake a sibling folder with the same prefix for the repo", function()
    assert.is_nil(actions.zone_key("/realms/haligtree-old/lua/x.lua", ROOT))
  end)
end)

describe("zone_name", function()
  it("sends tests to the Proving Grounds, wherever they nest", function()
    assert.equal("Proving Grounds", actions.zone_name("tests/core"))
  end)

  it("stores node_modules in the Endless Vault", function()
    assert.equal("Endless Vault", actions.zone_name("node_modules"))
  end)

  it("gives any other folder a place that never changes", function()
    assert.equal(actions.zone_name("lua/core"), actions.zone_name("lua/core"))
    local lore = require("yggdrasil.franchise").current()
    local places = actions.places_of(lore, require("yggdrasil.themes").current())
    assert.is_truthy(vim.tbl_contains(places, actions.zone_name("lua/core")))
  end)
end)

describe("should_announce", function()
  local fresh = { key = "lua/core", seen = {}, now = 100000, busy = false }

  it("announces a zone Claire has not walked into yet", function()
    assert.is_true(actions.should_announce(fresh))
  end)

  it("stays quiet in a zone already seen this session", function()
    assert.is_false(
      actions.should_announce(vim.tbl_extend("force", fresh, { seen = { ["lua/core"] = true } }))
    )
  end)

  it("waits out the cooldown after the last zone", function()
    local opts =
      vim.tbl_extend("force", fresh, { last_shown = fresh.now - actions.COOLDOWN_MS + 1 })
    assert.is_false(actions.should_announce(opts))
  end)

  it("never talks over another banner, like a grace Inde just found", function()
    assert.is_false(actions.should_announce(vim.tbl_extend("force", fresh, { busy = true })))
  end)

  it("has nothing to say without a zone", function()
    assert.is_false(
      actions.should_announce({ key = nil, seen = {}, now = fresh.now, busy = false })
    )
  end)
end)

describe("zone_names", function()
  it("never gives two of Claire's folders the same place", function()
    local keys = {}
    for index = 1, 40 do
      table.insert(keys, "src/room" .. index)
    end
    local names, seen = actions.zone_names(keys), {}
    for _, key in ipairs(keys) do
      assert.is_nil(seen[names[key]])
      seen[names[key]] = true
    end
  end)

  it("keeps Malenia's tests in the Proving Grounds and numbers the second wing", function()
    local names = actions.zone_names({ "tests/core", "tests/unit" })
    assert.equal("Proving Grounds", names["tests/core"])
    assert.equal("Proving Grounds II", names["tests/unit"])
  end)

  it("names a lone folder exactly as zone_name does", function()
    assert.equal(actions.zone_name("lua/core"), actions.zone_names({ "lua/core" })["lua/core"])
  end)
end)

describe("places_of", function()
  it("sends Inde's folders into her role's own world before the shared stage", function()
    local lore = { places = { "Backstage" } }
    local shiranui = { places = { "South Town", "Shiranui Dojo" } }
    assert.are.same(
      { "South Town", "Shiranui Dojo", "Backstage" },
      actions.places_of(lore, shiranui)
    )
  end)

  it("keeps Malenia's lore places when the region brings none", function()
    assert.are.same({ "Elphael" }, actions.places_of({ places = { "Elphael" } }, { name = "x" }))
    assert.are.same({ "Elphael" }, actions.places_of({ places = { "Elphael" } }, nil))
  end)

  it("never names a Danger Room folder after Elphael", function()
    local lore = require("yggdrasil.franchise.actions").lore("elizabeth")
    local danger_room = vim.iter(lore.regions):find(function(region)
      ---@cast region { name: string } vim.iter in 0.13 drops the element type
      return region.name == "danger_room"
    end)
    local places = actions.places_of(lore, danger_room)
    assert.is_true(vim.tbl_contains(places, "The Danger Room"))
    assert.is_false(vim.tbl_contains(places, "Elphael"))
  end)
end)
