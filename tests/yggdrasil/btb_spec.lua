-- The bridge's reactions to the events back-to-basics fires, with sound, voice and runes stubbed.
local stubbed = {
  "yggdrasil.sound",
  "yggdrasil.voice",
  "yggdrasil.runes",
  "yggdrasil.utils",
  "yggdrasil.banner",
  "back-to-basics",
}

describe("btb bridge", function()
  local played, said, spent, talking, awarded
  local saved = {}

  before_each(function()
    played, said, spent, talking, awarded = {}, {}, 0, false, {}
    for _, name in ipairs(stubbed) do
      saved[name] = package.loaded[name]
    end
    -- the shop remembers its greeting in state, never in the real one
    package.loaded["yggdrasil.utils"] = setmetatable({ write_state = function() end }, {
      __index = require("yggdrasil.utils"),
    })
    package.loaded["yggdrasil.sound"] = {
      play_first = function(events)
        table.insert(played, events[1])
      end,
      play = function(event)
        table.insert(played, event)
      end,
      speaking = function()
        return talking
      end,
    }
    package.loaded["yggdrasil.voice"] = {
      say = function(moment)
        table.insert(said, moment)
        return talking
      end,
    }
    package.loaded["yggdrasil.runes"] = {
      spend = function(amount)
        spent = spent + amount
      end,
      award = function(amount, opts)
        table.insert(awarded, { amount = amount, opts = opts })
      end,
    }
    package.loaded["yggdrasil.banner"] = { show = function() end }
    package.loaded["back-to-basics"] = { btb = function() end }
    package.loaded["yggdrasil.btb"] = nil
    require("yggdrasil.btb").setup()
  end)

  after_each(function()
    for _, name in ipairs(stubbed) do
      package.loaded[name] = saved[name]
    end
    package.loaded["yggdrasil.btb"] = nil
    pcall(vim.api.nvim_del_augroup_by_name, "yggdrasil_btb")
  end)

  it("has Claire say her line when Inde buys a hint", function()
    vim.api.nvim_exec_autocmds("User", { pattern = "BtbHint", data = { cost = 5 } })
    assert.are.same({ "hint" }, said)
    assert.are.same({ "hud_select" }, played)
  end)

  it("keeps the HUD click quiet while Claire talks Inde through the hint", function()
    talking = true
    vim.api.nvim_exec_autocmds("User", { pattern = "BtbHint", data = { cost = 5 } })
    assert.are.same({}, played)
  end)

  it("keeps the merchant silent when Inde buys a hint", function()
    local select = vim.ui.select
    ---@diagnostic disable-next-line: duplicate-set-field
    vim.ui.select = function(items, _, choose)
      choose(items[1])
    end
    require("yggdrasil.btb").before_hint(
      { id = "love-letter", hints_left = 2, cost = 5 },
      function()
        vim.api.nvim_exec_autocmds("User", { pattern = "BtbHint", data = { cost = 5 } })
      end
    )
    vim.ui.select = select
    assert.are.same({ "hud_select" }, played)
  end)

  it("pays Claire's love letter in runes without the merchant's visit", function()
    vim.api.nvim_exec_autocmds("User", {
      pattern = "BtbResult",
      data = { ok = true, outcome = "struggled", xp = 12, title = "Love letter" },
    })
    assert.are.same({ { amount = 12, opts = { merchant = false } } }, awarded)
    assert.are.same({}, played)
  end)

  it("still takes the hint's price out of the runes", function()
    vim.api.nvim_exec_autocmds("User", { pattern = "BtbHint", data = { cost = 5 } })
    assert.are.equal(5, spent)
  end)
end)
