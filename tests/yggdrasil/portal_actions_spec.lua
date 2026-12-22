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
            local cells = measure(actions.frame(kind, width, 24, raw)(row))
            assert.equal(width, cells, name)
          end
        end
      end
    end
  end)

  it("hides everything while Malenia crosses and nothing once she arrives", function()
    for name, kind in pairs(actions.KINDS) do
      for row = 0, 49 do
        local _, shut = measure(actions.frame(kind, 180, 50, 0.5)(row))
        local _, open = measure(actions.frame(kind, 180, 50, 1)(row))
        assert.equal(180, shut, name)
        assert.equal(0, open, name)
      end
    end
  end)

  it("only wears shades somebody paints", function()
    for _, kind in pairs(actions.KINDS) do
      for _, run in ipairs(actions.frame(kind, 120, 40, 0.2)(20)) do
        assert.is_true(run[2] >= 0 and run[2] <= actions.SHADES)
      end
    end
  end)
end)

describe("the crossings", function()
  local function lit(kind, row, raw)
    local cells = {}
    for _, run in ipairs(actions.frame(kind, 120, 40, raw)(row)) do
      for _ = 1, run[1] do
        cells[#cells + 1] = run[2] > 0
      end
    end
    return cells
  end

  it("brings Shar's moon in from the right and lets it leave by the left", function()
    local coming, leaving =
      lit(actions.KINDS.eclipse, 20, 0.13), lit(actions.KINDS.eclipse, 20, 0.85)
    assert.is_false(coming[1])
    assert.is_true(coming[120])
    assert.is_true(leaving[1])
    assert.is_false(leaving[120])
  end)

  it("raises the grace from the ground and lifts it off the page", function()
    assert.is_false(vim.tbl_contains(lit(actions.KINDS.grace, 0, 0.13), true))
    assert.is_true(vim.tbl_contains(lit(actions.KINDS.grace, 39, 0.13), true))
    assert.is_true(vim.tbl_contains(lit(actions.KINDS.grace, 0, 0.85), true))
    assert.is_false(vim.tbl_contains(lit(actions.KINDS.grace, 39, 0.85), true))
  end)

  it("opens Magik's disc on the floor and closes it there", function()
    for _, raw in ipairs({ 0.05, 0.95 }) do
      assert.is_false(vim.tbl_contains(lit(actions.KINDS.disc, 0, raw), true))
      assert.is_true(vim.tbl_contains(lit(actions.KINDS.disc, 39, raw), true))
    end
  end)

  it("writes one glyph per cell, so no row runs past the screen", function()
    for _, kind in pairs(actions.KINDS) do
      for row = 0, 39 do
        for _, run in ipairs(actions.frame(kind, 120, 40, 0.5)(row)) do
          assert.is_true(run[3] == nil or vim.fn.strdisplaywidth(run[3]) == run[1])
        end
      end
    end
  end)

  it("gives the three open worlds three different crossings", function()
    local seen = {}
    for key, world in pairs(require("yggdrasil.franchise.lore.elizabeth").universes) do
      if not world.sealed then
        local draw = actions.kind(world.travel).draw
        assert.is_function(draw, key)
        assert.is_nil(seen[draw], key)
        seen[draw] = true
      end
    end
  end)
end)

describe("kind", function()
  it("gives every open world a way to cross that somebody drew", function()
    local lore = require("yggdrasil.franchise.lore.elizabeth")
    for key, world in pairs(lore.universes) do
      local own = world.travel == "door"
      assert.is_true(world.sealed or own or actions.KINDS[world.travel] ~= nil, key)
    end
  end)

  it("opens the plain portal when Inde names none", function()
    assert.equal(actions.KINDS.portal, actions.kind(nil))
    assert.equal(actions.KINDS.portal, actions.kind("love letter"))
  end)
end)
