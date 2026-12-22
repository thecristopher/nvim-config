local opening = require("yggdrasil.opening.actions")
local kit = require("yggdrasil.opening.actions.kit")

local COLORS = setmetatable({ night = 0x101014, sky = 0x101014, water = 0x101014 }, {
  __index = function()
    return 0xE8B860
  end,
})

local function plant(scene, changes)
  return opening.plant(vim.tbl_extend("force", {
    scene = scene,
    columns = 100,
    lines = 30,
    seed = 7,
    commits = 30,
    days = 5,
  }, changes or {}))
end

-- what can be seen, a shape as dark as what stands behind it is not there yet
local function inked(rows)
  local cells = 0
  for _, row in ipairs(rows) do
    for _, cell in ipairs(row) do
      cells = cells + (cell[1] ~= " " and cell[2] ~= cell[3] and 1 or 0)
    end
  end
  return cells
end

for _, name in ipairs({ "shadowfell", "limgrave", "limbo" }) do
  describe("the scene of " .. name, function()
    it("fills Claire's screen and nothing past it", function()
      local rows = opening.compose(plant(name), 7000, COLORS)
      assert.equal(30, #rows)
      for _, row in ipairs(rows) do
        assert.equal(100, #row)
      end
    end)

    it("builds up from an almost empty sky", function()
      local scene = plant(name)
      local first = inked(opening.compose(scene, 0, COLORS))
      assert.is_true(inked(opening.compose(scene, 6000, COLORS)) > first * 3)
    end)

    it("ends its arrival as full as the scene that stays", function()
      local stays =
        inked(opening.compose(plant(name, { grown = true, name = false }), 9000, COLORS))
      local arrived = inked(
        opening.compose(plant(name, { grown = true, arriving = true, name = false }), 9000, COLORS)
      )
      assert.is_true(math.abs(stays - arrived) < stays * 0.05)
    end)

    it("moves while Inde rests under it", function()
      local scene = plant(name, { grown = true })
      local before = opening.compose(scene, 9000, COLORS)
      assert.is_false(vim.deep_equal(before, opening.compose(scene, 11000, COLORS)))
    end)

    it("fits a short window and one with no commits or days", function()
      for _, size in ipairs({ { 80, 10 }, { 81, 24 }, { 260, 70 } }) do
        local scene = plant(name, { columns = size[1], lines = size[2], commits = 0, days = 0 })
        assert.equal(size[2], #opening.compose(scene, 7000, COLORS))
      end
    end)

    it("names a color for everything it draws", function()
      local palette = require("yggdrasil.themes.actions").find(name).palette
      local own = opening.SCENES[name].colors(palette, function()
        return 1
      end)
      for tone in pairs(opening.SCENES[name].BODY) do
        assert.is_truthy(own[tone], tone)
      end
    end)
  end)
end

describe("a world without its own scene", function()
  it("grows the World Tree", function()
    assert.equal(opening.SCENES.tree, plant(nil).stage)
    assert.equal(opening.SCENES.tree, plant("haligtree").stage)
  end)
end)

describe("brightest", function()
  it("lets Malenia's strongest light win each cell", function()
    local glow = kit.brightest({
      { tone = "gold", map = { [3] = 0.5 }, power = 1 },
      { tone = "rot", map = { [3] = 0.9 }, power = 0.2 },
    })
    local lit, tone = glow(3)
    assert.equal(0.5, lit)
    assert.equal("gold", tone)
    assert.equal(0, (glow(4)))
  end)
end)
