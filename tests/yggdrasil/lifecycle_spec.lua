local engine = require("yggdrasil.engine")
local api = require("yggdrasil.api")

describe("Managed module lifecycle", function()
  local prior
  before_each(function()
    prior = engine.modules
    engine.modules = {}
  end)

  after_each(function()
    for _, name in ipairs({ "keys", "agents" }) do
      engine.stop(name)
    end
    engine.modules = prior
  end)

  it("starts, stops and restarts the inspector without duplicate commands", function()
    assert.is_true(api.start("keys"))
    assert.equal(2, vim.fn.exists(":YggKeys"))
    assert.is_true(api.stop("keys"))
    assert.equal(0, vim.fn.exists(":YggKeys"))
    assert.is_nil(api.modules().keys)
    assert.is_true(api.start("keys"))
    assert.equal(2, vim.fn.exists(":YggKeys"))
  end)

  it("stops agent observation and discards its session history", function()
    assert.is_true(api.start("agents"))
    local agents = require("yggdrasil.agents")
    agents.terminal("Codex", 7, true)
    assert.equal(1, #agents.history())
    assert.is_true(api.stop("agents"))
    agents.terminal("Codex", 8, true)
    assert.equal(0, #agents.history())
    assert.is_nil(agents.hub_item())
    assert.is_true(api.start("agents"))
    agents.terminal("Codex", 8, true)
    assert.equal(1, #agents.history())
  end)

  it("rejects legacy modules without changing their status", function()
    engine.modules.franchise = { ok = true, ms = 1 }
    assert.is_false(api.stop("franchise"))
    assert.is_true(api.modules().franchise.ok)
  end)
end)
