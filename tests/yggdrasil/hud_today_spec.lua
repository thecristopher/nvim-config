local today = require("yggdrasil.hud.actions.today")

local modules = {
  reviews = {
    hub_item = function()
      return { name = "Claire asked for a review", count = 2 }
    end,
  },
  music = {
    hub_item = function()
      return { name = "Inde's anniversary playlist" }
    end,
  },
  quiet = {
    hub_item = function()
      return nil
    end,
  },
  broken = {
    hub_item = function()
      error("Wesker sabotaged this one")
    end,
  },
  silent = {},
}

local function load(name)
  return modules[name]
end

describe("gather", function()
  it("keeps the order of the sources and marks where each item came from", function()
    local items = today.gather({ "reviews", "music" }, load)
    assert.equal("Claire asked for a review", items[1].name)
    assert.equal("music", items[2].source)
  end)

  it("skips a source with nothing to say about Malenia's day", function()
    assert.equal(1, #today.gather({ "quiet", "music" }, load))
  end)

  it("never lets one failing source empty the tab", function()
    local items = today.gather({ "broken", "reviews" }, load)
    assert.equal(1, #items)
    assert.equal("reviews", items[1].source)
  end)

  it("skips modules that are missing or offer no item", function()
    assert.same({}, today.gather({ "silent", "gone" }, load))
  end)
end)
