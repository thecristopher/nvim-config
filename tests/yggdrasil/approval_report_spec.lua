local report = require("yggdrasil.approval.actions.report")

local arc = { doubt_at = 30, turn_at = 60, devoted_at = 90, deltas = { shared_playlist = 12 } }

describe("approval report", function()
  it("shows how far Malenia is from her next stage and the next memory", function()
    local lines = report.progress({ points = 15 }, arc, 45, 90)
    assert.is_truthy(lines[1]:find("Guarded", 1, true))
    assert.is_truthy(lines[1]:find("15 of 30, then thawing", 1, true))
    assert.is_truthy(lines[2]:find("45 of 90, then a memory", 1, true))
  end)

  it("keeps the points alone once there is nothing left to reach", function()
    local devoted = { points = 95, fate = "turned", devoted = true }
    local lines = report.progress(devoted, arc, 240, nil)
    assert.same({ "Devoted   95", "Affinity  240" }, lines)
  end)

  it("fills the bar without ever overflowing it", function()
    for _, points in ipairs({ -5, 0, 15, 30, 80 }) do
      assert.equal(report.BAR, vim.fn.strchars(report.bar(points, 30)))
    end
  end)

  it("tells Claire what moves her most, her own taste first", function()
    assert.equal(1, report.moved_by(arc):find("shared playlist +12", 1, true))
  end)
end)
