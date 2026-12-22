local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")
local opening = require("yggdrasil.opening.actions")

local COLORS = setmetatable({}, {
  __index = function()
    return 0xE8B860
  end,
})

local function plant(changes)
  return opening.plant(vim.tbl_extend("force", {
    columns = 120,
    lines = 40,
    seed = 42,
    commits = 30,
    days = 10,
  }, changes or {}))
end

describe("canvas", function()
  it("packs Inde's dots into one braille cell", function()
    local page = canvas.new(2, 1)
    canvas.dot(page, 0, 0, 1)
    canvas.dot(page, 1, 3, 1)
    assert.equal("⢁", canvas.GLYPHS[page.mask[0]])
  end)

  it("ignores a dot outside the page", function()
    local page = canvas.new(2, 1)
    canvas.dot(page, -1, 0, 1)
    canvas.dot(page, 4, 0, 1)
    assert.is_nil(next(page.mask))
  end)

  it("reads the strokes Claire's letters are carved with", function()
    assert.same(
      { { { 1, 2 }, { 5, 2 } }, { { 5, 2 }, { 5, 9 } }, { { 0, 0 }, { 3, 4 } } },
      canvas.pieces("M1,2 H5 V9 M0,0 L3,4")
    )
  end)
end)

describe("growth", function()
  it("grows Malenia's repo the same tree every day", function()
    assert.same(growth.grow(240, 100, 7).nodes, growth.grow(240, 100, 7).nodes)
  end)

  it("grows another tree for Claire's repo", function()
    assert.is_false(vim.deep_equal(growth.grow(240, 100, 7).nodes, growth.grow(240, 100, 8).nodes))
  end)

  it("carries the thread from the ground to the world on top", function()
    local tree = growth.grow(240, 100, 7)
    local first, last = tree.thread[1], tree.thread[#tree.thread]
    assert.equal(100, first[2])
    assert.same({ tree.worlds[1].x, tree.worlds[1].y + tree.worlds[1].r }, last)
  end)

  it("keeps the trunk thicker than any bough", function()
    local tree = growth.grow(240, 100, 7)
    for _, node in ipairs(tree.nodes) do
      assert.is_true(node.r <= tree.nodes[1].r)
    end
  end)
end)

describe("opening", function()
  it("gives a busy fortnight more leaves than a quiet one", function()
    assert.is_true(#plant({ commits = 60 }).leaves > #plant({ commits = 0 }).leaves)
    assert.is_true(#plant({ commits = 0 }).leaves > 0)
  end)

  it("lights a lantern for each day Inde worked, four weeks at most", function()
    assert.equal(3, #plant({ days = 3 }).lanterns)
    assert.equal(28, #plant({ days = 90 }).lanterns)
  end)

  it("fills every cell at every moment, on small and wide screens", function()
    for _, screen in ipairs({ { 80, 24 }, { 120, 40 }, { 240, 50 } }) do
      local scene = plant({ columns = screen[1], lines = screen[2] })
      for elapsed = 0, opening.TIMES.leave.to, 1300 do
        local rows = opening.compose(scene, elapsed, COLORS)
        assert.equal(screen[2], #rows)
        for _, row in ipairs(rows) do
          assert.equal(screen[1], #row)
        end
      end
      assert.is_true(scene.words_row < screen[2] - 1)
    end
  end)

  it("ends in the dark", function()
    assert.is_true(opening.over(opening.TIMES.leave.to))
    assert.is_true(opening.words_alpha(opening.TIMES.leave.to) < 0.001)
  end)
end)

describe("opening requirements", function()
  local function blocked(changes)
    local here = { enabled = true, motion = true, columns = 120, lines = 40 }
    return opening.blocked(vim.tbl_extend("force", here, changes or {}))
  end

  it("plays for Malenia when there is room", function()
    assert.is_nil(blocked())
  end)

  it("says what is missing otherwise", function()
    for _, missing in ipairs({
      { enabled = false },
      { motion = false },
      { columns = 60 },
      { lines = 12 },
    }) do
      assert.is_string(blocked(missing))
    end
  end)
end)
