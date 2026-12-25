local approval = require("yggdrasil.approval") --[[@as table]]
local region = { name = "limbo", character = "Magik" }
local banter, random, affinity, enabled

local function pick(moment, role, opts)
  return banter.pick(moment, role, opts, random)
end

describe("affinity banter", function()
  before_each(function()
    package.loaded["yggdrasil.voice.banter"] = nil
    banter = require("yggdrasil.voice.banter")
    affinity, enabled = approval.affinity, vim.g.yggdrasil_banter
    random = function(n)
      return n and 1 or 0
    end
    approval.affinity = function(role)
      return role.name == "limbo" and 350 or 349
    end
  end)
  after_each(function()
    approval.affinity, vim.g.yggdrasil_banter = affinity, enabled
  end)

  it("keeps the unlock per role and cools down after one joke", function()
    assert.is_nil(pick("pushed", { name = "limgrave", character = "Aelith" }, {}))
    local joke = pick("pushed", region, {})
    assert.equal("daydreaming", joke.face)
    assert.equal("ahem", joke.next.opts.lead)
    assert.equal("flustered", joke.next.opts.face)
    assert.is_nil(pick("committed", region, {}))
  end)

  it("leaves failures, authored victories, quiet moments and ordinary rolls alone", function()
    assert.is_nil(pick("ci_failed", region, {}))
    for _, opts in ipairs({
      { line = "victory" },
      { quiet = true },
      { as = "Belasco" },
      { next = {} },
    }) do
      assert.is_nil(pick("pr_opened", region, opts))
    end
    vim.g.yggdrasil_banter = false
    assert.is_nil(pick("pushed", region, {}))
    vim.g.yggdrasil_banter = true
    random = function()
      return 0.08
    end
    assert.is_nil(pick("ci_passed", region, {}))
  end)
end)
