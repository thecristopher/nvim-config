local actions = require("yggdrasil.hub.actions")
local lore = require("yggdrasil.franchise").current()

local function always(value)
  return function()
    return value
  end
end

describe("pick_message", function()
  it("picks the first message at the bottom of the roll", function()
    assert.equal(lore.hub_messages[1], actions.pick_message(always(0)))
  end)

  it("picks the last message at the top of the roll", function()
    assert.equal(lore.hub_messages[#lore.hub_messages], actions.pick_message(always(0.9999)))
  end)
end)

describe("spaced", function()
  it("carves Malenia into wide capitals", function()
    assert.equal("M  A  L  E  N  I  A", actions.spaced("Malenia"))
  end)

  it("leaves a short name like Mohg readable", function()
    assert.equal("M  O  H  G", actions.spaced("mohg"))
  end)
end)

describe("shimmer_level", function()
  it("lights up where the band is passing", function()
    local mid_sweep = actions.SHIMMER.sweep / 2
    local lit = 0
    for col = 0, 120 do
      lit = math.max(lit, actions.shimmer_level(col, 0, mid_sweep, 120))
    end
    assert.equal(actions.SHIMMER_LEVELS, lit)
  end)

  it("rests between sweeps", function()
    assert.equal(0, actions.shimmer_level(40, 0, actions.SHIMMER.sweep + 100, 120))
  end)
end)

describe("embers", function()
  local function spawned()
    return actions.spawn_ember(always(0.5), 100, 40, { drift = "rise", speed = { 1.6, 4.0 } })
  end

  it("rise as time passes", function()
    local ember = spawned()
    local start = ember.y
    actions.step_ember(ember, 500)
    assert.is_true(ember.y < start)
  end)

  it("burn out once their life is spent", function()
    local ember = spawned()
    actions.step_ember(ember, ember.life + 1)
    assert.is_false(actions.ember_alive(ember))
  end)

  it("glow hottest early in their flight", function()
    local ember = spawned()
    actions.step_ember(ember, ember.life * 0.15)
    local _, level = actions.ember_look(ember)
    assert.equal(actions.EMBER_LEVELS, level)
  end)

  it("scale their count to the window", function()
    assert.is_true(actions.ember_budget(200, 50) > actions.ember_budget(80, 24))
  end)
end)

describe("weather", function()
  local petals = actions.weather("haligtree")

  it("gives every region its own sky", function()
    for _, region in ipairs(require("yggdrasil.themes.actions").regions()) do
      assert.equal(lore.weather[region.name], actions.weather(region.name))
    end
  end)

  it("falls back to the Haligtree's petals for a region it does not know", function()
    assert.equal(lore.weather.haligtree, actions.weather("raccoon_city"))
  end)

  it("lets Malenia's rot petals drift down from the top", function()
    local petal = actions.spawn_ember(always(0.5), 100, 40, actions.weather("haligtree"))
    local start = petal.y
    actions.step_ember(petal, 500)
    assert.is_true(start < 40 * 0.25)
    assert.is_true(petal.y > start)
  end)

  it("lets a rot petal wither once it reaches the floor of the window", function()
    local petal = actions.spawn_ember(always(0.5), 100, 40, petals)
    petal.y = 40
    assert.is_false(actions.ember_alive(petal))
  end)

  it("draws rot petals with the Haligtree's glyphs", function()
    local petal = actions.spawn_ember(always(0.5), 100, 40, petals)
    actions.step_ember(petal, petal.life * 0.15)
    local glyph = actions.ember_look(petal, petals)
    assert.equal("󰧰", glyph)
  end)
end)

describe("quill", function()
  it("writes nothing before it starts", function()
    assert.equal(0, actions.typed(20, 0))
  end)

  it("never writes past the message", function()
    assert.equal(20, actions.typed(20, 60 * 1000))
  end)

  it("lifts off the page once the message lingers long enough", function()
    assert.is_true(actions.quill_done(20, 60 * 1000))
    assert.is_false(actions.quill_visible(20, 60 * 1000))
  end)
end)

describe("occupied", function()
  it("marks both cells of a wide character", function()
    local taken = actions.occupied({ { " ", 1 }, { "龍", 2 }, { " ", 1 } })
    assert.same({ [1] = true, [2] = true }, taken)
  end)
end)

describe("heart_lit", function()
  it("lights one heart in every few along a row", function()
    local lit = 0
    for index = 1, 9 do
      lit = lit + (actions.heart_lit(index, 1, 0) and 1 or 0)
    end
    assert.equal(9 / actions.HEART_EVERY, lit)
  end)

  it(
    "walks the light one heart along on the next step, like the hearts around her mirror",
    function()
      assert.equal(actions.heart_lit(1, 1, 0), actions.heart_lit(2, 1, actions.HEART_STEP_MS))
    end
  )

  it("starts every row one heart later so the ring reads as one chase", function()
    assert.equal(actions.heart_lit(2, 1, 0), actions.heart_lit(1, 2, 0))
  end)
end)

describe("guest messages", function()
  local stage = {
    hub_messages = { "Lights, camera, refactor" },
    hud = { guest_messages = { "What are you buying? A cleaner commit?" } },
  }

  it("reads Elizabeth's own line on most nights", function()
    local rolls = { 0.5, 0 }
    local roll = function()
      return table.remove(rolls, 1)
    end
    assert.equal("Lights, camera, refactor", actions.pick_message(roll, stage))
  end)

  it("now and then reads a line another world lent her", function()
    local rolls = { 0.05, 0 }
    local roll = function()
      return table.remove(rolls, 1)
    end
    assert.equal("What are you buying? A cleaner commit?", actions.pick_message(roll, stage))
  end)
end)

describe("region messages", function()
  local stage = { hub_messages = { "Lights, camera, refactor" } }
  local westview = { name = "westview", hub_messages = { "Westview had fewer side effects" } }

  it("lets Wanda speak only of her own world while she plays", function()
    assert.equal(
      "Westview had fewer side effects",
      actions.pick_message(always(0), stage, westview)
    )
  end)

  it("falls back to the stage's lines for a role without its own", function()
    assert.equal(
      "Lights, camera, refactor",
      actions.pick_message(always(0), stage, { name = "understudy" })
    )
  end)
end)

describe("occupied with a margin", function()
  it("keeps the weather out of the gaps between Malenia's spaced letters", function()
    local taken = actions.occupied({ { "M", 1 }, { " ", 1 }, { " ", 1 }, { "A", 1 } }, 2)
    assert.is_true(taken[1] and taken[2] and taken[5] or false)
    assert.is_nil(taken[6])
  end)
end)
