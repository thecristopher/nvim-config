local actions = require("yggdrasil.combat.actions")

describe("word_at", function()
  local line = "    col = word.col - 1"

  it("finds the symbol the cursor is inside", function()
    assert.same({ start = 10, width = 4 }, actions.word_at(line, 12))
  end)

  it("takes the next symbol when Claire's cursor sits on an operator", function()
    assert.same({ start = 10, width = 4 }, actions.word_at(line, 8))
  end)

  it("finds nothing past the last symbol", function()
    assert.is_nil(actions.word_at("x = 1   ", 7))
  end)
end)

describe("corner_cells", function()
  it("puts Malenia's four corners just outside the box", function()
    local cells = actions.corner_cells({ row = 9, col = 19, width = 6, height = 1 })
    assert.same({
      { row = 9, col = 19 },
      { row = 9, col = 26 },
      { row = 11, col = 26 },
      { row = 11, col = 19 },
    }, cells)
  end)
end)

describe("reticle_box", function()
  local word = { row = 10, col = 20, width = 6 }

  it("starts wide and tall around the symbol", function()
    local box = actions.reticle_box(word, 0)
    assert.same({
      row = 8,
      col = 20 - 1 - actions.RETICLE_PAD,
      width = 6 + actions.RETICLE_PAD * 2,
      height = 3,
    }, box)
  end)

  it("closes tight on the symbol once it locks", function()
    assert.same({ row = 9, col = 19, width = 6, height = 1 }, actions.reticle_box(word, 1))
  end)
end)

describe("laser_col", function()
  it("sweeps Leon's laser from the edge of the window to the target", function()
    assert.equal(4, actions.laser_col(4, 40, 0))
    assert.equal(22, actions.laser_col(4, 40, 0.5))
    assert.equal(40, actions.laser_col(4, 40, 1))
  end)
end)

describe("seal_for", function()
  it("gives a fold the same locked door every time", function()
    local suits = { "spade", "heart", "club", "diamond" }
    assert.equal(actions.seal_for(suits, 13), actions.seal_for(suits, 13))
    assert.equal("heart", actions.seal_for(suits, 1))
    assert.equal("spade", actions.seal_for(suits, 4))
  end)
end)

describe("big_undo", function()
  it("rewinds only when Claire undoes a real chunk of the letter", function()
    assert.is_true(actions.big_undo(10, 13))
    assert.is_false(actions.big_undo(10, 11))
    assert.is_false(actions.big_undo(0, 0))
  end)
end)

describe("travelled", function()
  it("knows an undo from typing", function()
    assert.is_true(actions.travelled({ cur = 5, last = 5 }, { cur = 4, last = 5 }))
  end)

  it("knows a redo from typing", function()
    assert.is_true(actions.travelled({ cur = 4, last = 5 }, { cur = 5, last = 5 }))
  end)

  it("lets Inde type a new line without a rewind", function()
    assert.is_false(actions.travelled({ cur = 5, last = 5 }, { cur = 6, last = 6 }))
  end)

  it("lets Inde type after an undo without a rewind", function()
    assert.is_false(actions.travelled({ cur = 3, last = 5 }, { cur = 6, last = 6 }))
  end)

  it("waits for a first reading", function()
    assert.is_false(actions.travelled(nil, { cur = 1, last = 1 }))
  end)
end)

describe("rewound_to", function()
  it("lights the tape from the bottom up", function()
    assert.equal(20, actions.rewound_to(10, 20, 0))
    assert.equal(15, actions.rewound_to(10, 20, 0.5))
    assert.equal(10, actions.rewound_to(10, 20, 1))
  end)
end)

describe("coin_at", function()
  local from, to = { row = 20, col = 10 }, { row = 40, col = 100 }

  it("leaves the cursor and lands on the rune counter", function()
    assert.same(from, actions.coin_at(from, to, 0))
    assert.same(to, actions.coin_at(from, to, 1))
  end)

  it("rises above the straight line halfway, like a coin tossed", function()
    local mid = actions.coin_at(from, to, 0.5)
    assert.is_true(mid.row < 30)
    assert.equal(55, mid.col)
  end)
end)

describe("toast_row", function()
  it("slides the pickup up into place", function()
    assert.equal(42, actions.toast_row(40, 0))
    assert.equal(40, actions.toast_row(40, 1))
  end)
end)

describe("every franchise's combat", function()
  for _, name in ipairs({ "elden_ring", "resident_evil", "elizabeth" }) do
    it(name .. " draws four reticle corners and a seal for every fold", function()
      local combat = require("yggdrasil.franchise.actions").lore(name).skin.combat
      assert.equal(4, #combat.reticle)
      assert.is_true(#combat.seal > 0)
      for _, key in ipairs({ "parry", "rewind", "relic" }) do
        assert.is_true(vim.api.nvim_strwidth(combat[key]) >= 1, name .. "." .. key)
      end
    end)
  end
end)
