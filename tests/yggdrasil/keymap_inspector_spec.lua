local inspector = require("yggdrasil.keys.inspector")

describe("effective keymaps", function()
  it("marks Claire's global mapping as shadowed by her buffer mapping", function()
    local rows = inspector.rows(
      { { lhs = "<F5>", desc = "Debug" } },
      { { lhs = "<F5>", desc = "Run" } }
    )
    assert.equal("buffer", rows[1].scope)
    assert.equal("shadowed", rows[2].scope)
  end)

  it("keeps Malenia's unrelated global mapping", function()
    local rows = inspector.rows({ { lhs = "w" } }, { { lhs = "b" } })
    assert.equal("global", rows[2].scope)
  end)
end)
