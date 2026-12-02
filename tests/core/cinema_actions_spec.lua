local actions = require("core.cinema.actions")

describe("letterbox_rows", function()
  it("starts with the bars hidden as Malenia's fight ends", function()
    assert.equal(0, actions.letterbox_rows(50, 0))
  end)

  it("holds the bars at their full share in the middle of the scene", function()
    assert.equal(6, actions.letterbox_rows(50, 0.5))
  end)

  it("slides the bars out again by the end", function()
    assert.equal(0, actions.letterbox_rows(50, 1))
  end)

  it("keeps at least one row on Claire's tiny split", function()
    assert.equal(1, actions.letterbox_rows(4, 0.5))
  end)
end)

describe("letterboxed", function()
  it("frames Radahn felled as a cutscene", function()
    assert.is_true(actions.letterboxed("felled"))
  end)

  it("leaves a quiet grace without bars", function()
    assert.is_false(actions.letterboxed("grace"))
  end)
end)

describe("damage", function()
  it("hits the same foe for the same damage every time", function()
    assert.equal(
      actions.damage("lua_ls:undefined-global"),
      actions.damage("lua_ls:undefined-global")
    )
  end)

  it("stays a three digit number like Malenia's strikes", function()
    local damage = actions.damage("ts:2304")
    assert.is_true(damage >= 100 and damage <= 999)
  end)
end)

describe("strongest", function()
  it("shows the foes Inde felled the most first", function()
    assert.same({ "b", "a" }, actions.strongest({ a = 1, b = 3 }))
  end)

  it("shows no more than the cap when Claire clears a whole file", function()
    local kills = { a = 1, b = 1, c = 1, d = 1, e = 1 }
    assert.equal(actions.DAMAGE_MAX, #actions.strongest(kills))
  end)
end)

describe("damage_rise", function()
  it("starts on the line Leon struck", function()
    assert.equal(0, actions.damage_rise(0))
  end)

  it("ends the full rise above it", function()
    assert.equal(actions.DAMAGE_RISE, actions.damage_rise(1))
  end)
end)

describe("lantern_level", function()
  it("keeps the lines around Claire's cursor in full light", function()
    assert.equal(0, actions.lantern_level(actions.LANTERN_LIT))
  end)

  it("dims the first step right past the light", function()
    assert.equal(1, actions.lantern_level(actions.LANTERN_LIT + 1))
  end)

  it("leaves the far end of the hall in the deepest dark", function()
    assert.equal(#actions.LANTERN_KEEP, actions.lantern_level(200))
  end)
end)

describe("burnt", function()
  it("leaves Inde's page whole before the fire starts", function()
    for row = 1, 10 do
      assert.equal(0, actions.burnt(row, 10, 80, 0, actions.BURN_RAGGED))
    end
  end)

  it("burns every row away by the end", function()
    for row = 1, 10 do
      assert.equal(80, actions.burnt(row, 10, 80, 1, 0))
    end
  end)

  it("burns the top row ahead of the bottom one", function()
    assert.is_true(actions.burnt(1, 20, 80, 0.5, 0) > actions.burnt(20, 20, 80, 0.5, 0))
  end)
end)

describe("ragged_edges", function()
  it("gives every row an edge within the ragged range", function()
    for _, edge in ipairs(actions.ragged_edges(30, 14)) do
      assert.is_true(edge >= 0 and edge <= actions.BURN_RAGGED)
    end
  end)

  it("draws the same edge for the same seed", function()
    assert.same(actions.ragged_edges(8, 214), actions.ragged_edges(8, 214))
  end)
end)

describe("burn_chunks", function()
  it("draws the glowing edge after the burnt cells", function()
    assert.same({
      { "  ", "EldenBurnt" },
      { "░", "EldenBurn1" },
      { "▒", "EldenBurn2" },
      { "▓", "EldenBurn3" },
    }, actions.burn_chunks(2, 10))
  end)

  it("never draws the edge past the end of the row", function()
    assert.same(
      { { "         ", "EldenBurnt" }, { "░", "EldenBurn1" } },
      actions.burn_chunks(9, 10)
    )
  end)
end)

describe("transitions", function()
  local function page(win, buf, extra)
    return vim.tbl_extend(
      "force",
      { win = win, buf = buf, buftype = "", floating = false },
      extra or {}
    )
  end

  it("burns the page when Claire opens another file in the same window", function()
    assert.is_true(actions.transitions(page(1000, 1), page(1000, 2)))
  end)

  it("stays still when the cursor only moves to Malenia's split", function()
    assert.is_false(actions.transitions(page(1000, 1), page(1001, 2)))
  end)

  it("stays still when the same buffer comes back", function()
    assert.is_false(actions.transitions(page(1000, 1), page(1000, 1)))
  end)

  it("leaves pickers and terminals alone", function()
    assert.is_false(actions.transitions(page(1000, 1, { buftype = "terminal" }), page(1000, 2)))
  end)

  it("needs a page that was left first", function()
    assert.is_false(actions.transitions(nil, page(1000, 2)))
  end)
end)
