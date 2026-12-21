local universe = require("yggdrasil.franchise.universe")
local lore = require("yggdrasil.franchise.lore.elizabeth")
local disc = require("yggdrasil.shutter.actions.disc")
describe("Atlas worlds", function()
  it("shares an IP without leaking regional overrides", function()
    local areas = {}
    for _, region in ipairs(lore.regions) do
      assert.is_truthy(lore.universes[region.universe])
      areas[region.name] = universe.resolve(lore, region)
    end
    assert.equal("The Camp", areas.moonrise_towers.home)
    assert.equal("Site of Grace", areas.limgrave.home)
    assert.equal("Limbo", areas.limbo.home)
    assert.equal("Westview", areas.westview.home)
    assert.equal(areas.limbo.projects, areas.westview.projects)
    assert.equal("Home", universe.resolve({}, {}).home)
  end)
  it("covers every cell at arrival and clears every cell at rest", function()
    for _, effect in ipairs({ "portal", "eclipse" }) do
      for _, width in ipairs({ 1, 76, 137, 250 }) do
        for _, cover in ipairs({ 0, 0.2, 0.7, 1 }) do
          for row = 0, 23 do
            local cells, solid = 0, 0
            for _, span in ipairs(disc.row(effect, width, 24, row, cover, 0.22)) do
              cells = cells + span[1]
              if span[2] > 0 then
                solid = solid + span[1]
              end
            end
            assert.equal(width, cells)
            if cover == 0 or cover == 1 then
              assert.equal(cover * width, solid)
            end
          end
        end
      end
    end
  end)
  it("recalls a verified recovery only for a different companion", function()
    local memory = { hero = "Triss", ticket = "DEV-123", failures = 3 }
    local overview = require("yggdrasil.campaign.overview")
    assert.is_nil(overview.reaction(memory, "Triss"))
    local line = assert(overview.reaction(memory, "Magik"))
    assert.is_truthy(line:find("DEV-123", 1, true))
    assert.is_truthy(line:find("3 lost", 1, true))
    assert.is_truthy(line:find("Triss", 1, true))
  end)
end)
