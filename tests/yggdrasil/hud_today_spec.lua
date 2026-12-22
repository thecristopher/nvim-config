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

describe("clicks on the HUD", function()
  local text = require("yggdrasil.hud.actions.text")

  it("lands on the row and the column the layout drew", function()
    local left = { { "▎ ", hit = { focus = "items", index = 4, width = 10 } }, { "Vows    " } }
    local right = { { "Letters", hit = { focus = "chest", index = 1, width = 7 } } }
    local _, _, _, hits = text.compose(text.indent(text.beside({ left }, 10, { right }, 2), 3))
    assert.equal(4, text.hit_at(hits, 0, 3).index)
    assert.equal(4, text.hit_at(hits, 0, 12).index)
    assert.is_nil(text.hit_at(hits, 0, 13))
    assert.equal("chest", text.hit_at(hits, 0, 15).focus)
    assert.is_nil(text.hit_at(hits, 1, 3))
    assert.is_nil(text.hit_at(nil, 0, 0))
  end)
end)
