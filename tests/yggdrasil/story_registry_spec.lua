local stories = require("yggdrasil.voice.story_registry")
local director = require("yggdrasil.voice.director")

describe("Companion stories", function()
  it("accepts original role writing without changing the director", function()
    assert.is_true(stories.register({
      name = "Test Companion",
      writing = { third = "Take one small step." },
      scenes = {},
    }))
    local data = {}
    local ctx = { time = 1, project = "fixture" }
    assert.is_nil(director.advance(data, "Test Companion", "trial_failed", ctx))
    assert.is_nil(director.advance(data, "Test Companion", "trial_failed", ctx))
    assert.equal(
      "Take one small step.",
      director.advance(data, "Test Companion", "trial_failed", ctx)
    )
    assert.is_false(stories.chapters("Test Companion"))
  end)
  it("preserves existing relationships and rejects invalid lore", function()
    assert.equal("Aelith", stories.margin_from("Shadowheart"))
    assert.equal("_limbo", stories.handoff_suffix("Magik"))
    assert.is_false(stories.register({ name = "Invalid", scenes = { broken = true } }))
    assert.is_false(stories.register({ name = "Aelith" }))
    local data = {}
    assert.is_nil(director.advance(data, "Unknown Companion", "morning", { time = 1 }))
    assert.same({}, data)
  end)
end)

describe("Scarlet Witch continuity", function()
  it("remembers test setbacks without changing another companion's state", function()
    local data = { roles = { Aelith = { commits = 12 } } }
    local ctx = { time = 1, project = "haligtree" }
    assert.is_true(stories.has("Scarlet Witch"))
    assert.is_true(stories.chapters("Scarlet Witch"))
    director.advance(data, "Scarlet Witch", "trial_failed", ctx)
    director.advance(data, "Scarlet Witch", "trial_failed", ctx)
    local line = director.advance(data, "Scarlet Witch", "trial_failed", ctx)
    assert.equal(stories.writing("Scarlet Witch", "third"), line)
    assert.same({ commits = 12 }, data.roles.Aelith)
    assert.equal(
      stories.writing("Scarlet Witch", "recovered"),
      director.advance(data, "Scarlet Witch", "trial_passed", ctx)
    )
  end)
end)

describe("Scarlet Witch approval", function()
  it("requires a careful repair before turning and retains her own weekly record", function()
    local approval = require("yggdrasil.approval.actions")
    local bonds = require("yggdrasil.approval.bonds")
    local lore = require("yggdrasil.franchise.lore.elizabeth")
    local arc = lore.script.westview.arc
    local week = "2026-12-14"
    local role = { key = "elizabeth/westview", arc = arc }
    local saved = { week = week, role = role.key, points = 90, doubted = true }
    assert.is_false(approval.ready_to_turn(saved, arc))
    local root, scene = bonds.update(saved, week, role, function(state)
      return approval.witness(state, "shipped_fix", arc, week)
    end)
    assert(root)
    assert.equal("turned", scene)
    assert.equal("turned", root.roles[role.key].weekly.fate)
    local next_week = bonds.read(root, "2026-12-21", role)
    assert.equal("turned", next_week.last)
    assert.is_nil(root.roles["elizabeth/limgrave"])
  end)
end)
