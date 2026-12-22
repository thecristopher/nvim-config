local actions = require("yggdrasil.portal.actions")

-- how many cells a row has, and how many of them are lit
local function measure(runs)
  local cells, solid = 0, 0
  for _, run in ipairs(runs) do
    cells = cells + run[1]
    solid = solid + (run[2] > 0 and run[1] or 0)
  end
  return cells, solid
end

describe("cover", function()
  it("starts open, holds shut while the next world is announced and ends open", function()
    assert.equal(0, actions.cover(0))
    assert.equal(1, actions.cover(actions.CLOSE_UNTIL))
    assert.equal(1, actions.cover((actions.CLOSE_UNTIL + actions.OPEN_FROM) / 2))
    assert.near(0, actions.cover(1), 0.0001)
  end)
end)

describe("row", function()
  it("fills every row exactly, whatever Claire's window and way to cross", function()
    for name, kind in pairs(actions.KINDS) do
      for _, width in ipairs({ 1, 76, 137, 250 }) do
        for _, raw in ipairs({ 0, 0.1, 0.22, 0.5, 0.8, 1 }) do
          for row = 0, 23 do
            local cells = measure(actions.row(kind, width, 24, row, raw))
            assert.equal(width, cells, name)
          end
        end
      end
    end
  end)

  it("hides everything while Malenia crosses and nothing once she arrives", function()
    for name, kind in pairs(actions.KINDS) do
      for row = 0, 49 do
        local _, shut = measure(actions.row(kind, 180, 50, row, 0.5))
        local _, open = measure(actions.row(kind, 180, 50, row, 1))
        assert.equal(180, shut, name)
        assert.equal(0, open, name)
      end
    end
  end)

  it("only wears shades somebody paints", function()
    for _, kind in pairs(actions.KINDS) do
      for _, run in ipairs(actions.row(kind, 120, 40, 20, 0.2)) do
        assert.is_true(run[2] >= 0 and run[2] <= actions.SHADES)
      end
    end
  end)
end)

describe("kind", function()
  it("gives every open world a way to cross that somebody drew", function()
    local lore = require("yggdrasil.franchise.lore.elizabeth")
    for key, world in pairs(lore.universes) do
      local own = world.travel == "grace" or world.travel == "door"
      assert.is_true(world.sealed or own or actions.KINDS[world.travel] ~= nil, key)
    end
  end)

  it("opens the plain portal when Inde names none", function()
    assert.equal(actions.KINDS.portal, actions.kind(nil))
    assert.equal(actions.KINDS.portal, actions.kind("love letter"))
  end)
end)
