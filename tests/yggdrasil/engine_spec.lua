local engine = require("yggdrasil.engine")

describe("engine setup", function()
  local previous, franchise
  before_each(function()
    previous = engine.modules
    franchise = package.loaded["yggdrasil.franchise"]
    engine.modules = {}
  end)

  after_each(function()
    engine.modules = previous
    package.loaded["yggdrasil.franchise"] = franchise
  end)

  it("does not start Malenia's module twice", function()
    local calls = 0
    package.loaded["yggdrasil.franchise"] = {
      setup = function()
        calls = calls + 1
      end,
    }
    assert.is_true(engine.load("franchise"))
    assert.is_true(engine.load("franchise"))
    assert.equal(1, calls)
  end)

  it("records why the skin cannot start after a failed franchise", function()
    package.loaded["yggdrasil.franchise"] = {
      setup = function()
        error("Claire's world could not load")
      end,
    }
    assert.is_false(engine.load("franchise"))
    assert.is_false(engine.load("skin"))
    assert.equal("Requires franchise", engine.status().skin.error)
  end)

  it("keeps the setup report private", function()
    engine.modules.franchise = { ok = true, ms = 1 }
    local status = engine.status()
    status.franchise.ok = false
    assert.is_true(engine.status().franchise.ok)
  end)
end)
