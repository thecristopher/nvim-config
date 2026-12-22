local dive = require("yggdrasil.opening.actions.dive")
local opening = require("yggdrasil.opening.actions")
local trips = require("yggdrasil.opening.actions.journey")

local WORLDS = {
  { region = "limgrave", title = "Limgrave", order = 4, color = "#E8B860" },
  { region = "shadowfell", title = "Shadowfell", order = 5, color = "#B090E0" },
  { region = "limbo", title = "Limbo", order = 8, color = "#E06050" },
}
local RISEN = opening.TIMES.words.to
local TONES = { text = "#FFFFFF", hint = "#AAAAAA" }
local COLORS = setmetatable({ night = 0x101014 }, {
  __index = function()
    return 0xE8B860
  end,
})

local function choosing()
  local trip = trips.begin(WORLDS, "limbo")
  trips.advance(trip, RISEN)
  return trip
end

describe("the journey of the week", function()
  it("starts on the world Claire is in", function()
    assert.equal("limbo", trips.world(trips.begin(WORLDS, "limbo")).region)
    assert.equal("limgrave", trips.world(trips.begin(WORLDS, "raccoon")).region)
  end)

  it("waits for a choice once the tree has risen", function()
    local trip = trips.begin(WORLDS, "limbo")
    trips.advance(trip, RISEN - 1)
    assert.equal("rise", trip.phase)
    trips.advance(trip, RISEN)
    assert.equal("choose", trip.phase)
    trips.advance(trip, RISEN * 100)
    assert.equal("choose", trip.phase)
  end)

  it("skips the growth when Malenia presses a key", function()
    local trip = trips.begin(WORLDS, "limbo")
    trips.press(trip, "x", 1000)
    assert.equal("choose", trip.phase)
    assert.equal(RISEN, trips.clock(trip, 1000))
  end)

  it("walks the worlds and wraps around", function()
    local trip = choosing()
    trips.press(trip, "<Right>", RISEN)
    assert.equal("limgrave", trips.world(trip).region)
    trips.press(trip, "h", RISEN)
    assert.equal("limbo", trips.world(trip).region)
  end)

  it("ignores the keys that mean nothing here", function()
    local trip = choosing()
    trips.press(trip, "x", RISEN)
    assert.equal("choose", trip.phase)
    assert.equal(3, trip.at)
  end)

  it("travels to the world Inde picks", function()
    local trip = choosing()
    trips.press(trip, "l", RISEN)
    trips.press(trip, "<CR>", RISEN)
    assert.same({ "travel", true }, { trip.phase, trip.chosen })
    assert.equal("limgrave", trips.world(trip).region)
  end)

  it("goes to this week's world when nobody chooses", function()
    local trip = choosing()
    trips.press(trip, "l", RISEN)
    trips.press(trip, "<Esc>", RISEN)
    assert.equal("travel", trip.phase)
    assert.is_nil(trip.chosen)
    assert.equal("limbo", trips.world(trip).region)
  end)

  it("climbs the thread before it dives, and shows the last frame before it arrives", function()
    local trip = choosing()
    trips.press(trip, "<CR>", RISEN)
    assert.equal(0, trips.held(trip, RISEN).thread)
    assert.is_nil(trips.dived(trip, RISEN + trips.CLIMB))
    assert.equal(1, trips.held(trip, RISEN + trips.CLIMB).thread)
    local over = RISEN + trips.CLIMB + trips.DIVE
    trips.advance(trip, over)
    assert.same({ "travel", 1 }, { trip.phase, trips.dived(trip, over) })
    trips.advance(trip, over + 66)
    assert.equal("arrived", trip.phase)
  end)

  it("names every world when they fit, and only Claire's when they do not", function()
    local trip = choosing()
    assert.equal(4, #trips.words(trip, RISEN, { columns = 120, lines = 40, words_row = 36 }, TONES))
    local narrow = trips.words(trip, RISEN, { columns = 30, lines = 40, words_row = 36 }, TONES)
    assert.equal(2, #narrow)
    assert.equal("‹ Limbo ›", narrow[1].text)
  end)
end)

describe("the dive", function()
  local scene = opening.plant({
    columns = 80,
    lines = 24,
    seed = 7,
    commits = 10,
    days = 3,
    here = 8,
    scene = "tree",
  })
  local rows = opening.compose(scene, RISEN, COLORS)

  it("starts where the disc hangs", function()
    local world = scene.tree.worlds[8]
    local camera = dive.camera(scene, world, 0)
    assert.same({ 1, world.x, world.y, world.r }, { camera.zoom, camera.x, camera.y, camera.r })
  end)

  it("fills every cell on the way", function()
    for _, raw in ipairs({ 0.1, 0.5, 0.9 }) do
      local seen = dive.through(rows, scene, raw, COLORS)
      assert.equal(24, #seen)
      for _, row in ipairs(seen) do
        assert.equal(80, #row)
      end
    end
  end)

  it("ends in the night Malenia's world begins with", function()
    for _, row in ipairs(dive.through(rows, scene, 1, COLORS)) do
      for _, cell in ipairs(row) do
        assert.equal(COLORS.night, cell[3])
      end
    end
  end)

  it("moves the thread when the tree aims at another world", function()
    local planted = opening.plant({
      columns = 80,
      lines = 24,
      seed = 7,
      commits = 10,
      days = 3,
      here = 8,
    })
    planted.stage.aim(planted, 4)
    local last, world = planted.tree.thread[#planted.tree.thread], planted.tree.worlds[4]
    assert.same({ world.x, world.y + world.r }, last)
  end)
end)
