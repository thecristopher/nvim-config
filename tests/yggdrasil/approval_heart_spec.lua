local heart = require("yggdrasil.approval.actions.heart")

describe("the approval heart", function()
  it("fills as Malenia warms and breaks when Claire lets her down", function()
    assert.equal("󰋕", heart.label("guarded", 0))
    assert.equal("󰋑", heart.label("devoted", 0))
    assert.equal("󰋑 +7", heart.label("guarded", 7))
    assert.equal("󰋔 -3", heart.label("turned", -3))
    assert.equal("red", heart.color("guarded", -3))
  end)

  it("asks for Claire's answer beside the heart while Malenia waits", function()
    assert.equal("󰋑 +7 ?", heart.label("guarded", 7, true))
    assert.equal("󰋕", heart.label("guarded", 0, false))
  end)

  it("lets a few go for a small gain and never floods the corner", function()
    assert.is_true(heart.count(1) >= 3)
    assert.equal(heart.count(50), heart.count(500))
  end)

  it("flies up from the heart, inside its air, until nothing is left", function()
    -- the heart sits close to the right edge, so its air has little room on that side
    local air = { origin = 26, width = 34, height = 9 }
    local first = heart.flight(1, 0, air)[1]
    assert.equal(8, first.row)
    assert.is_true(math.abs(first.col - 26) <= 1)
    local last = heart.duration(14)
    for elapsed = 0, last, 20 do
      for _, one in ipairs(heart.flight(14, elapsed, air)) do
        assert.is_true(one.row >= 0 and one.row <= 8)
        assert.is_true(one.col >= 0 and one.col <= 32)
      end
    end
    assert.same({}, heart.flight(14, last, air))
  end)

  it("finds the heart by its last place in the bar, in cells", function()
    assert.equal(6, heart.column("󰋑 …é  󰋑 +7 ", "󰋑 +7"))
    assert.is_nil(heart.column(" STANCE ", "󰋑"))
  end)

  it("waits for every transition, however short, and not for a quiet float", function()
    assert.is_true(heart.covers({ width = 120, height = 40, zindex = 260 }, 120, 40))
    assert.is_true(heart.covers({ width = 120, height = 3, zindex = 240 }, 120, 40))
    assert.is_true(heart.covers({ width = 114, height = 38, zindex = 20 }, 120, 40))
    assert.is_false(heart.covers({ width = 120, height = 5, zindex = 40 }, 120, 40))
    assert.is_false(heart.covers({ width = 60, height = 5, zindex = 250 }, 120, 40))
  end)
end)

describe("a moment that moves her", function()
  local approval, module, themes, before
  local popped = {}

  before_each(function()
    popped = {}
    module = require("yggdrasil.approval.heart")
    themes = require("yggdrasil.themes")
    before = { pop = module.pop, current = themes.current }
    ---@diagnostic disable-next-line: duplicate-set-field
    module.pop = function(moved)
      table.insert(popped, moved)
    end
    local lore = require("yggdrasil.franchise").current()
    ---@diagnostic disable-next-line: duplicate-set-field
    themes.current = function()
      for _, region in ipairs(lore.regions) do
        if region.name == "limgrave" then
          return region
        end
      end
    end
    approval = require("yggdrasil.approval")
  end)

  after_each(function()
    module.pop, themes.current = before.pop, before.current
  end)

  it("stirs her heart with what it was worth, and settles once Inde looks", function()
    approval.witness("ci_passed")
    vim.wait(1000, function()
      return #popped > 0
    end)
    assert.equal(1, #popped)
    assert.is_true(popped[1] > 0)
    module.pop = before.pop
    module.pop(popped[1])
    assert.is_truthy(module.statusline():find("+" .. popped[1], 1, true))
    module.seen()
    assert.is_nil(module.statusline():find("+", 1, true))
  end)
end)
