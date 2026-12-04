-- The fight the btb plugin announces after every run, read by yggdrasil/btb to stage it. The plugin lives
-- in the btb clone, so a change on either side that breaks the other shows up here.
local root = vim.g.yggdrasil_btb_dir or vim.fn.expand("~/Documents/GitHub/back-to-basics")
local found = vim.fn.filereadable(root .. "/lua/back-to-basics/actions/arena.lua") == 1

if not found then
  describe("btb fight", function()
    it("needs the back-to-basics clone to check it", function()
      pending("no back-to-basics clone at " .. root)
    end)
  end)
  return
end

vim.opt.rtp:append(root)
local arena = require("back-to-basics.actions.arena")
local actions = require("yggdrasil.btb.actions")

describe("btb fight", function()
  it("stages any exercise Claire tries, not only the final level", function()
    local fight = arena.fight({
      id = "hash-maps",
      title = "Hash maps",
      total = 4,
      passed = 1,
      practice = true,
      failures = { { name = "keeps the playlist in order" } },
    })
    assert.equal(3, fight.remaining)
    assert.is_false(fight.onsite)
    assert.is_true(fight.practice)
    assert.equal("keeps the playlist in order", fight.fallen)
    local coach = { onsite = "Onsite Trial", training = "Sparring" }
    assert.equal("Hash maps", actions.fight_name(fight, "Nemesis", coach))
  end)

  it("names the region's boss when Malenia reaches the final level", function()
    local fight = arena.fight({ id = "lru", title = "LRU", total = 2, passed = 0, onsite = true })
    local coach = { onsite = "Onsite Trial", training = "Sparring" }
    assert.equal("Malenia  ·  Onsite Trial", actions.fight_name(fight, "Malenia", coach))
  end)

  it("stages nothing for a run that counted no tests", function()
    assert.is_nil(arena.fight({ id = "x", total = 0 }))
  end)
end)
