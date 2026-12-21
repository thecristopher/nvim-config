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
    assert.equal("Triss", stories.margin_from("Shadowheart"))
    assert.equal("_limbo", stories.handoff_suffix("Magik"))
    assert.is_false(stories.register({ name = "Invalid", scenes = { broken = true } }))
    assert.is_false(stories.register({ name = "Triss" }))
    local data = {}
    assert.is_nil(director.advance(data, "Unknown Companion", "morning", { time = 1 }))
    assert.same({}, data)
  end)
end)
