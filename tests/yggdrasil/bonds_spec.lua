local bonds = require("yggdrasil.approval.bonds")
local director = require("yggdrasil.voice.director")
local line = require("yggdrasil.voice.continuity").line
local week = "2026-12-07"
local arc = { doubt_at = 30, turn_at = 90, devoted_at = 200 }
local sh = { key = "elizabeth/shadowfell", arc = arc }
local aelith = { key = "elizabeth/limgrave", arc = arc }
local function gain(n)
  return function(state)
    return vim.tbl_extend("force", state, { points = state.points + n })
  end
end

describe("permanent bonds", function()
  it("migrates the old week even when the other character plays first", function()
    local legacy = {
      week = week,
      role = sh.key,
      points = 45,
      head_start = 15,
      chose = { doubting = { answer = "Stay" } },
      endings = { [aelith.key] = "devoted" },
    }
    local root = bonds.update(legacy, week, aelith, gain(5))
    root = vim.json.decode(vim.json.encode(root))
    local state, bond = bonds.read(root, week, sh)
    assert.same(legacy, state)
    assert.equal(30, bond.affinity)
    assert.equal(week, bond.unlocked[1])
    assert.equal(5, root.roles[aelith.key].affinity)
    assert.equal(20, root.roles[aelith.key].weekly.points)
  end)
  it("retains first milestones and ignores Monday bonuses and losses", function()
    local root = bonds.update(
      { week = week, role = sh.key, points = 200, devoted = true, fate = "turned" },
      "2026-12-14",
      sh,
      gain(-2)
    )
    local state, bond = bonds.read(root, "2026-12-14", sh)
    assert.equal(13, state.points)
    assert.equal(200, bond.affinity)
    assert.equal(week, bond.first.devoted)
    assert.equal(3, #bond.unlocked)
    assert.is_nil(state.devoted)
    assert.is_nil(bonds.update(root, week, sh, gain(2)))
  end)
  it("plays unlocked memories once in order", function()
    local data = {}
    for i = 1, 3 do
      assert.equal(
        line("Aelith", "bond" .. i),
        director.advance(data, "Aelith", "editor_idle", { time = i, tier = 3 })
      )
    end
    assert.equal(
      line("Aelith", "relaxed"),
      director.advance(data, "Aelith", "editor_idle", { time = 4, tier = 3 })
    )
  end)
  it("remembers a switch across an intervening event and greets only once", function()
    local data = {}
    director.advance(data, "Aelith", "morning", { time = 1, tier = 2 })
    director.advance(data, "Shadowheart", "editor_done", { time = 10 })
    director.advance(data, "Aelith", "editor_done", { time = 90000, tier = 2 })
    local ctx = { time = 90001, tier = 2, day = "2026-12-14" }
    assert.equal(
      line("Aelith", "handoff2"),
      director.advance(data, "Aelith", "region_arrived", ctx)
    )
    assert.is_nil(director.advance(data, "Aelith", "morning", ctx))
    assert.equal(
      line("Aelith", "return3"),
      director.advance(data, "Aelith", "morning", { time = 180001, tier = 3 })
    )
  end)
end)
