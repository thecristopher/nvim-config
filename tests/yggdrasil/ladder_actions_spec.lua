local actions = require("yggdrasil.ladder.actions")

local ladder = { "Auntie Ethel", "Dror Ragzlin", "Balthazar", "Ketheric Thorm", "Viconia DeVir" }
local full = { day = "2026-12-08", health = actions.MAX, deaths = 0 }

-- a state with this much health
local function at(health, deaths)
  return { day = "2026-12-08", health = health, deaths = deaths or 0 }
end

describe("Aelith's week", function()
  local title_of = require("yggdrasil.boss.actions").title_of
  local lore = require("yggdrasil.franchise").current()

  it("walks from Margit's gate to the first Elden Lord, each with a title", function()
    assert.same({
      "Margit, the Fell Omen",
      "Godrick the Grafted",
      "Rennala, Queen of the Full Moon",
      "Starscourge Radahn",
      "Godfrey, First Elden Lord",
    }, vim.tbl_map(title_of, lore.ladders.limgrave))
  end)

  it("never makes Inde fight Malenia, who may be Elizabeth in another world", function()
    for _, week in pairs(lore.ladders) do
      assert.is_false(vim.tbl_contains(week, "Malenia"))
    end
  end)

  it("leaves a boss without a title by its name", function()
    assert.equal("Auntie Ethel", title_of("Auntie Ethel"))
  end)

  it("only titles bosses the lore has", function()
    local known = vim.list_extend(
      vim.tbl_values(lore.bosses),
      vim.iter(lore.ladders):fold({}, function(all, _, week)
        return vim.list_extend(all, week)
      end)
    )
    for name in pairs(lore.titles) do
      assert.is_true(vim.tbl_contains(known, name), name)
    end
  end)
end)

describe("rung", function()
  it("starts Claire's week on the first rung", function()
    assert.equal(1, actions.rung(1, 5))
  end)

  it("reaches the last rung on Friday", function()
    assert.equal(5, actions.rung(5, 5))
  end)

  it("keeps the weekend on the last rung", function()
    assert.equal(5, actions.rung(6, 5))
    assert.equal(5, actions.rung(0, 5))
  end)

  it("never climbs past a short ladder", function()
    assert.equal(3, actions.rung(4, 3))
  end)
end)

describe("boss", function()
  it("sends Auntie Ethel on Monday and Viconia on Friday", function()
    assert.equal("Auntie Ethel", actions.boss(ladder, 1))
    assert.equal("Viconia DeVir", actions.boss(ladder, 5))
  end)
end)

describe("current", function()
  it("keeps today's wounds", function()
    assert.same(at(40, 1), actions.current(at(40, 1), "2026-12-08"))
  end)

  it("wakes Malenia at full health on a new day", function()
    assert.same(
      { day = "2026-12-09", health = actions.MAX, deaths = 0 },
      actions.current(at(40, 1), "2026-12-09")
    )
  end)
end)

describe("damage", function()
  it("hits gently on Monday", function()
    assert.equal(20, actions.damage("ci_failed", 1))
  end)

  it("hits twice as hard on Friday", function()
    assert.equal(40, actions.damage("ci_failed", 5))
  end)

  it("ignores moments that are no failure", function()
    assert.is_nil(actions.damage("map_opened", 3))
  end)
end)

describe("mend", function()
  it("mends Inde a little when her tests pass", function()
    assert.equal(8, actions.mend("trial_passed", nil))
  end)

  it("mends more the more the character cares", function()
    assert.equal(12, actions.mend("trial_passed", "devoted"))
  end)
end)

describe("take", function()
  it("takes the blow from today's boss", function()
    local state, change, died = actions.take(full, "trial_failed", 1, nil)
    assert.equal(88, state.health)
    assert.equal(-12, change)
    assert.is_false(died)
  end)

  it("never mends past full health", function()
    local state = actions.take(at(95), "shipped_release", 1, nil)
    assert.equal(actions.MAX, state.health)
  end)

  it("kills Claire when Viconia's blow takes the last of her health, and revives her", function()
    local state, _, died = actions.take(at(30), "ci_failed", 5, nil)
    assert.is_true(died)
    assert.equal(actions.MAX, state.health)
    assert.equal(1, state.deaths)
  end)

  it("leaves the state alone for moments worth nothing", function()
    local state, change = actions.take(full, "map_opened", 1, nil)
    assert.equal(full, state)
    assert.is_nil(change)
  end)
end)

describe("condition", function()
  it("reads danger near the end", function()
    assert.equal("danger", actions.condition(25))
    assert.equal("hurt", actions.condition(50))
    assert.equal("fine", actions.condition(90))
  end)
end)

describe("taunts", function()
  it("always taunts when Ketheric's blow pushes Claire into danger", function()
    assert.is_true(actions.taunts(50, 25, 0.99))
  end)

  it("taunts now and then while the condition holds", function()
    assert.is_true(actions.taunts(95, 88, 0.1))
    assert.is_false(actions.taunts(95, 88, 0.9))
  end)
end)

describe("ahead", function()
  it("lists Wednesday's boss and the ones still to come", function()
    assert.same({ "Balthazar", "Ketheric Thorm", "Viconia DeVir" }, actions.ahead(ladder, 3))
  end)

  it("leaves only Viconia on the weekend", function()
    assert.same({ "Viconia DeVir" }, actions.ahead(ladder, 0))
  end)
end)

describe("the ladder in the HUD", function()
  local bar = require("yggdrasil.ladder")
  local utils = require("yggdrasil.utils")
  local themes = require("yggdrasil.themes")
  local read, current, region

  before_each(function()
    read, current = utils.read_json_state, themes.current
    region = "limgrave"
    rawset(themes, "current", function()
      return { name = region }
    end)
    rawset(utils, "read_json_state", function()
      return { day = os.date("%Y-%m-%d"), health = 40, deaths = 2 }
    end)
  end)

  after_each(function()
    rawset(utils, "read_json_state", read)
    rawset(themes, "current", current)
  end)

  it("names today's boss with Claire's health and deaths", function()
    local item = assert(bar.hub_item())
    assert.equal(require("yggdrasil.boss.actions").title_of(assert(bar.boss())), item.name)
    assert.equal(2, item.count)
    assert.is_truthy(item.desc:find("Health 40/", 1, true))
  end)

  it("stays out of a region without a ladder", function()
    region = "haligtree"
    assert.is_nil(bar.hub_item())
  end)
end)
