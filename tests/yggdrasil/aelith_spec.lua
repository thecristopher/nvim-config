local approval = require("yggdrasil.approval.actions")
local bonds = require("yggdrasil.approval.bonds")
local lore = require("yggdrasil.franchise.actions").lore("elizabeth")
local check = require("yggdrasil.voice.studio.actions.check")
local plain = require("yggdrasil.voice.studio.actions").plain
local script = lore.script.limgrave
local function lines(stage, moment)
  return table.concat(script.stages[stage].takes[moment], " ")
end

describe("Aelith in Limgrave", function()
  it("keeps her own dialogue and valid Fish cues for every stage", function()
    local other = {}
    for _, stage in pairs(lore.script.shadowfell.stages) do
      for _, takes in pairs(stage.takes) do
        for _, take in ipairs(takes) do
          other[plain(take)] = true
        end
      end
    end
    for _, stage in pairs(script.stages) do
      for moment, takes in pairs(stage.takes) do
        for _, take in ipairs(takes) do
          assert.is_true(check.markup_ok(take), take)
          assert.is_true(check.holes_ok(take, moment), take)
          assert.is_nil(other[plain(take)], take)
          assert.is_nil(take:lower():find("ahem"), take)
        end
      end
    end
  end)

  it("keeps the same words without Fish and leaves quiet moments alone", function()
    for _, name in ipairs(approval.STAGES) do
      local written = assert(approval.staged(lore.voices.limgrave, name))
      for _, moment in ipairs(require("yggdrasil.voice.actions").MOMENTS) do
        assert.same(vim.tbl_map(plain, script.stages[name].takes[moment]), written[moment])
      end
      assert.is_nil(written.message_written)
      assert.is_truthy(lines(name, "message_written"):find("Try finger, but hole", 1, true))
    end
  end)

  it("turns a wager into an invitation as trust grows", function()
    assert.is_nil(lines("guarded", "trial_passed"):find("kiss"))
    assert.is_truthy(lines("thawing", "trial_passed"):find("Slower this time"))
    assert.is_truthy(lines("turned", "trial_passed"):find("sitting a little closer"))
    assert.is_truthy(lines("devoted", "trial_passed"):find("riding lesson"))
  end)

  it("recommends a teammate before celebrating the actual handoff", function()
    local studio = require("yggdrasil.voice.studio.actions")
    local takes = script.stages.thawing.takes
    local analysis = studio.written(takes.ticket_analyzed, nil, {
      ticket = "ER-42",
      priority = "High",
      developer = "Malenia",
    })
    assert.is_truthy(table.concat(analysis, " "):find("I'd pick Malenia", 1, true))
    local director = require("yggdrasil.voice.director")
    local data = {}
    assert.is_nil(director.advance(data, "Aelith", "ticket_analyzed", { time = 1 }))
    local reply = assert(director.advance(data, "Aelith", "quest_delegated", { time = 2 }))
    assert.is_truthy(reply:find("Gold sign answered", 1, true))
  end)

  it("offers a rematch after a losing streak while she is warming up", function()
    local director = require("yggdrasil.voice.director")
    local data = {}
    local ctx = { time = 100, project = "Mistwood", stage = "thawing" }
    for _ = 1, 3 do
      director.advance(data, "Aelith", "trial_failed", ctx)
    end
    local reply = assert(director.advance(data, "Aelith", "trial_passed", ctx))
    assert.is_truthy(reply:find("Double or nothing?", 1, true))
  end)

  it("keeps her own weekly fight and lifetime bond when the role changes", function()
    local role = { key = "elizabeth/limgrave", arc = script.arc }
    local other = { key = "elizabeth/shadowfell", arc = lore.script.shadowfell.arc }
    local week = "2026-12-07"
    local function win(state)
      return vim.tbl_extend(
        "force",
        state,
        { points = state.points + script.arc.deltas.boss_felled }
      )
    end
    local root = bonds.update({}, week, role, win)
    root = bonds.update(root, week, other, win)
    assert.equal(7, bonds.read(root, week, role).points)
    local state, bond = bonds.read(root, "2026-12-14", role)
    assert.equal(0, state.points)
    assert.equal(7, bond.affinity)
  end)
end)
