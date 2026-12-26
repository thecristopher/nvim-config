local day = require("yggdrasil.summon.actions.day")

-- Claire's anniversary, the day Claude works through while she writes Inde a love note
local ANNIVERSARY = "2026-12-18"

local function ended(at, failed, files)
  return { at = at, failed = failed or false, files = files or 0 }
end

describe("add_turn", function()
  it("counts the turns and failures of the day", function()
    local worked = day.add_turn(nil, ANNIVERSARY, ended(100, false, 2))
    worked = day.add_turn(worked, ANNIVERSARY, ended(200, true, 0))
    assert.equal(2, worked.turns)
    assert.equal(1, worked.failed)
    assert.equal(200, worked.last_at)
  end)

  it("starts a new day when the stored one is old", function()
    local yesterday = day.add_turn(nil, "2026-12-17", ended(100))
    local today = day.add_turn(yesterday, ANNIVERSARY, ended(200))
    assert.equal(1, today.turns)
    assert.equal(ANNIVERSARY, today.date)
  end)

  it("keeps only the last turns with their time", function()
    local worked = nil
    for at = 1, day.KEPT_ENDS + 5 do
      worked = day.add_turn(worked, ANNIVERSARY, ended(at))
    end
    assert.equal(day.KEPT_ENDS, #worked.ends)
    assert.equal(6, worked.ends[1].at)
  end)
end)

describe("add_cost", function()
  it("keeps the highest cost each session reported", function()
    local spent = day.add_cost(nil, ANNIVERSARY, "malenia", 1.5)
    spent = day.add_cost(spent, ANNIVERSARY, "malenia", 1.2)
    spent = day.add_cost(spent, ANNIVERSARY, "claire", 0.5)
    assert.equal(2, day.total_cost(spent))
  end)

  it("ignores a report without a session or a cost", function()
    local spent = day.add_cost(nil, ANNIVERSARY, nil, 3)
    spent = day.add_cost(spent, ANNIVERSARY, "inde", nil)
    assert.equal(0, day.total_cost(spent))
  end)
end)

describe("a session carried over midnight", function()
  local EVE = "2026-12-17"

  it("counts only what it cost today", function()
    local spent = day.add_cost(nil, EVE, "claire", 4)
    spent = day.add_cost(spent, ANNIVERSARY, "claire", 5)
    assert.equal(1, day.total_cost(spent))
  end)

  it("remembers its cost through a day it slept", function()
    local spent = day.add_cost(nil, "2026-12-16", "claire", 4)
    spent = day.add_cost(spent, EVE, "malenia", 1)
    spent = day.add_cost(spent, ANNIVERSARY, "claire", 5)
    assert.equal(1, day.total_cost(spent))
  end)

  it("counts everything when it was started over", function()
    local spent = day.add_cost(nil, EVE, "claire", 4)
    spent = day.add_cost(spent, ANNIVERSARY, "claire", 0.5)
    assert.equal(0.5, day.total_cost(spent))
  end)

  it("costs nothing while it only stands there", function()
    local seen = day.see_cost(day.see_cost(nil, EVE, 4), ANNIVERSARY)
    local spent = day.add_cost(nil, ANNIVERSARY, "claire", seen.cost, seen.base)
    assert.equal(0, day.total_cost(spent))
  end)

  it("starts from the last cost this editor saw", function()
    local seen = day.see_cost(day.see_cost(nil, EVE, 4), ANNIVERSARY, 4.5)
    assert.same({ cost = 4.5, date = ANNIVERSARY, base = 4 }, seen)
  end)
end)

describe("away", function()
  it("tallies only the turns that ended during the rest", function()
    local worked = day.add_turn(nil, ANNIVERSARY, ended(50, false, 4))
    worked = day.add_turn(worked, ANNIVERSARY, ended(150, false, 2))
    worked = day.add_turn(worked, ANNIVERSARY, ended(160, true, 1))
    assert.same({ turns = 2, failed = 1, files = 3 }, day.away(worked, 100))
  end)

  it("says nothing when no turn ended since", function()
    local worked = day.add_turn(nil, ANNIVERSARY, ended(50))
    assert.is_nil(day.away(worked, 100))
    assert.is_nil(day.away(nil, 100))
  end)
end)

describe("recap", function()
  it("tells what got done while Inde was away", function()
    local said = assert(day.recap({ turns = 2, failed = 1, files = 1 }))
    assert.equal("claude_while_away", said.moment)
    assert.same({ turns = "2 tasks", files = "one file" }, said.vars)
  end)

  it("says no files when the work changed none", function()
    local said = assert(day.recap({ turns = 1, failed = 0, files = 0 }))
    assert.same({ turns = "one task", files = "no files" }, said.vars)
  end)

  it("owns up when every turn failed", function()
    assert.equal("claude_failed", day.recap({ turns = 1, failed = 1, files = 0 }).moment)
  end)

  it("stays quiet when nothing ended", function()
    assert.is_nil(day.recap(nil))
  end)
end)

describe("today", function()
  it("sums the day for the HUD", function()
    local worked = day.add_turn(nil, ANNIVERSARY, ended(100, true))
    worked = day.add_cost(worked, ANNIVERSARY, "claire", 0.75)
    assert.same(
      { turns = 1, failed = 1, cost = 0.75, last_at = 100 },
      day.today(worked, ANNIVERSARY)
    )
  end)

  it("has nothing for a day with no turn yet", function()
    assert.is_nil(day.today(day.empty(ANNIVERSARY), ANNIVERSARY))
    assert.is_nil(day.today(day.add_turn(nil, "2026-12-17", ended(1)), ANNIVERSARY))
  end)
end)

describe("dollars", function()
  it("writes cents", function()
    assert.equal("$1.50", day.dollars(1.5))
  end)
end)
