local events = require("yggdrasil.events")
local public = require("yggdrasil.api")

describe("engine events", function()
  it("requires Claire's repository for a test result", function()
    local valid = events.validate("TrialPassed", { root = "/terrasave" })
    assert.is_true(valid)
    assert.is_false(events.validate("TrialPassed", {}))
  end)

  it("keeps the event contract private when Malenia reads it", function()
    local contract = public.events()
    contract.TrialPassed.root = "number"
    assert.equal("string", public.events().TrialPassed.root)
  end)

  it("rejects an unknown event", function()
    assert.is_false(events.validate("Umbrella", {}))
  end)

  it("lets Inde observe a result and unsubscribe twice", function()
    local seen = {}
    local stop = public.subscribe("TrialPassed", function(data)
      table.insert(seen, data.root)
    end)
    local engine = require("yggdrasil.engine")
    engine.emit("TrialPassed", { root = "/haligtree" })
    stop()
    stop()
    engine.emit("TrialPassed", { root = "/terrasave" })
    assert.same({ "/haligtree" }, seen)
  end)
end)
