local actions = require("yggdrasil.approval.actions")

local arc = { doubt_at = 15, turn_at = 45, devoted_at = 100 }
local week = "2026-12-07"
local day = "2026-12-08"
local role = "elizabeth/shadowfell"

-- a state with this many points, and anything else it needs
local function at(points, extra)
  return vim.tbl_extend("force", actions.fresh(week, role), { points = points }, extra or {})
end

describe("current", function()
  it("keeps the approval Claire earned this week", function()
    local saved = at(30)
    assert.same(saved, actions.current(saved, week, role))
  end)

  it("starts over on Monday", function()
    assert.equal(0, actions.current(at(30, { week = "2026-11-30" }), week, role).points)
  end)

  it("starts over when another character takes the week", function()
    assert.equal(0, actions.current(at(30), week, "elizabeth/haligtree").points)
  end)

  it("starts over from an empty state file", function()
    assert.equal(0, actions.current(nil, week, role).points)
  end)

  it("remembers that last week ended with Claire devoted", function()
    local last_week = at(110, { week = "2026-11-30", fate = "turned", devoted = true })
    assert.equal("devoted", actions.current(last_week, week, role).last)
  end)

  it("remembers a week that only turned or only sealed", function()
    assert.equal(
      "turned",
      actions.current(at(60, { week = "2026-11-30", fate = "turned" }), week, role).last
    )
    assert.equal(
      "sealed",
      actions.current(at(9, { week = "2026-11-30", fate = "sealed" }), week, role).last
    )
  end)

  it("remembers nothing of a week another character took", function()
    local malenia = at(110, { week = "2026-11-30", role = "elizabeth/haligtree", fate = "turned" })
    assert.is_nil(actions.current(malenia, week, role).last)
  end)

  it("remembers Claire's devoted week after Malenia took the week between", function()
    local malenia = at(20, {
      week = "2026-11-30",
      role = "elizabeth/haligtree",
      endings = { [role] = "devoted" },
    })
    assert.equal("devoted", actions.current(malenia, week, role).last)
  end)

  it("keeps how Malenia's week ended for her next turn", function()
    local malenia = at(110, { week = "2026-11-30", role = "elizabeth/haligtree", fate = "turned" })
    assert.equal("turned", actions.current(malenia, week, role).endings["elizabeth/haligtree"])
  end)

  it("keeps the endings while Claire's week goes on", function()
    local saved = at(30, { endings = { ["elizabeth/haligtree"] = "sealed" } })
    assert.equal("sealed", actions.current(saved, week, role).endings["elizabeth/haligtree"])
  end)

  it("remembers a week that ended unturned as sealed, even with no weekend start", function()
    assert.equal("sealed", actions.current(at(30, { week = "2026-11-30" }), week, role).last)
  end)
end)

describe("witness", function()
  it("warms her up when Inde's tests pass", function()
    local state = actions.witness(at(0), "trial_passed", arc, day)
    assert.equal(2, state.points)
  end)

  it("cools her down when CI breaks", function()
    local state = actions.witness(at(10), "ci_failed", arc, day)
    assert.equal(7, state.points)
  end)

  it("ignores moments worth nothing, like opening the map", function()
    local state, scene = actions.witness(at(10), "map_opened", arc, day)
    assert.equal(10, state.points)
    assert.is_nil(scene)
  end)

  it("never sinks below the floor, so Wesker's worst week can be climbed back from", function()
    local state = actions.witness(at(actions.FLOOR), "ci_failed", arc, day)
    assert.equal(actions.FLOOR, state.points)
  end)

  it("plays the doubting scene when Inde's tests first cross the doubt line", function()
    local state, scene = actions.witness(at(14), "trial_passed", arc, day)
    assert.equal("doubting", scene)
    assert.is_true(state.doubted)
  end)

  it("plays the doubting scene only once a week", function()
    local _, scene = actions.witness(at(20, { doubted = true }), "trial_passed", arc, day)
    assert.is_nil(scene)
  end)

  it("never plays the doubting scene in a sealed week", function()
    local _, scene = actions.witness(at(14, { fate = "sealed" }), "trial_passed", arc, day)
    assert.is_nil(scene)
  end)

  it("marks her doubted when she turns, so doubting never plays after it", function()
    local state = actions.witness(at(42), "pr_opened", arc, day)
    assert.is_true(state.doubted)
  end)

  it("plays the turning scene when Malenia's PR crosses the line", function()
    local state, scene = actions.witness(at(42), "pr_opened", arc, day)
    assert.equal("turned", scene)
    assert.equal("turned", state.fate)
  end)

  it("plays the turning scene only once", function()
    local _, scene = actions.witness(at(60, { fate = "turned" }), "pr_opened", arc, day)
    assert.is_nil(scene)
  end)

  it("plays the devoted scene once she turned and approval reaches it", function()
    local state, scene = actions.witness(at(98, { fate = "turned" }), "ci_passed", arc, day)
    assert.equal("devoted", scene)
    assert.is_true(state.devoted)
  end)

  it("never turns her in a sealed week", function()
    local state, scene = actions.witness(at(44, { fate = "sealed" }), "pr_opened", arc, day)
    assert.is_nil(scene)
    assert.equal("sealed", state.fate)
  end)

  it("leaves the state it was given untouched", function()
    local before = at(10)
    actions.witness(before, "pr_opened", arc, day)
    assert.equal(10, before.points)
  end)

  it("counts each moment on its day", function()
    local state = actions.witness(at(0), "trial_passed", arc, day)
    state = actions.witness(state, "trial_passed", arc, day)
    assert.same({ [day] = { trial_passed = 2 } }, state.history)
  end)

  it("leaves no trace of a moment that moves her not", function()
    assert.is_nil(actions.witness(at(0), "map_opened", arc, day).history)
  end)

  it("values a moment the way her own arc says", function()
    local tender = vim.tbl_extend("force", arc, { deltas = { trial_passed = 5, woke = 1 } })
    assert.equal(5, actions.witness(at(0), "trial_passed", tender, day).points)
    assert.equal(1, actions.witness(at(0), "woke", tender, day).points)
  end)

  it("keeps the shared value for a moment her arc does not mention", function()
    local tender = vim.tbl_extend("force", arc, { deltas = { trial_passed = 5 } })
    assert.equal(actions.DELTAS.ci_passed, actions.witness(at(0), "ci_passed", tender, day).points)
  end)

  it("holds the turn until the week sees what her arc needs", function()
    local proud = vim.tbl_extend("force", arc, { turn_needs = { "boss_felled", "boss_fell" } })
    local state, scene = actions.witness(at(42, { doubted = true }), "pr_opened", proud, day)
    assert.is_nil(scene)
    assert.is_nil(state.fate)
  end)

  it("turns her when Margit says his last words, a moment worth no points", function()
    local proud = vim.tbl_extend("force", arc, { turn_needs = { "boss_felled", "boss_fell" } })
    local state, scene = actions.witness(at(50, { doubted = true }), "boss_fell", proud, day)
    assert.equal("turned", scene)
    assert.equal(50, state.points)
  end)

  it("turns her the moment Malenia falls once approval is there", function()
    local proud = vim.tbl_extend("force", arc, { turn_needs = { "boss_felled", "boss_fell" } })
    local _, scene = actions.witness(at(50, { doubted = true }), "boss_felled", proud, day)
    assert.equal("turned", scene)
  end)
end)

describe("tally and settle", function()
  it("counts a long turn outside the editor without opening a scene", function()
    local state = actions.tally(at(14), "claude_wrapped", arc, day)
    assert.equal(14 + actions.DELTAS.claude_wrapped, state.points)
    assert.is_nil(state.doubted)
  end)

  it("opens the scene the count reached once the editor settles it", function()
    local state, scene = actions.settle(at(arc.doubt_at), arc)
    assert.equal("doubting", scene)
    assert.is_true(state.doubted)
  end)

  it("settles nothing when no line was crossed", function()
    local state, scene = actions.settle(at(1), arc)
    assert.is_nil(scene)
    assert.same(at(1), state)
  end)
end)

describe("waiting_on", function()
  local proud = vim.tbl_extend("force", arc, { turn_needs = { "boss_felled", "boss_fell" } })

  it("names what she waits for once approval reached the turn", function()
    assert.same(
      { "boss_felled", "boss_fell" },
      actions.waiting_on(at(50, { doubted = true }), proud)
    )
  end)

  it("waits on nothing below the turn or once the boss fell", function()
    assert.is_nil(actions.waiting_on(at(20), proud))
    local felled = at(50, { history = { [day] = { boss_felled = 1 } } })
    assert.is_nil(actions.waiting_on(felled, proud))
  end)

  it("waits on nothing for an arc that needs nothing", function()
    assert.is_nil(actions.waiting_on(at(50), arc))
  end)
end)

describe("by_day", function()
  it("adds up each day of Inde's week in order", function()
    local state = at(0, {
      history = {
        ["2026-12-09"] = { ci_failed = 1 },
        ["2026-12-08"] = { pr_opened = 1, trial_passed = 2 },
      },
    })
    assert.same({
      { day = "2026-12-08", points = actions.DELTAS.pr_opened + 2 * actions.DELTAS.trial_passed },
      { day = "2026-12-09", points = actions.DELTAS.ci_failed },
    }, actions.by_day(state, arc))
  end)
end)

describe("seal", function()
  it("seals a week that reached Saturday before she turned", function()
    local state, scene = actions.seal(at(30), 6)
    assert.equal("sealed", scene)
    assert.equal("sealed", state.fate)
  end)

  it("leaves Friday's date night alone", function()
    local _, scene = actions.seal(at(30), 5)
    assert.is_nil(scene)
  end)

  it("never seals a week where she already turned", function()
    local _, scene = actions.seal(at(60, { fate = "turned" }), 0)
    assert.is_nil(scene)
  end)
end)

describe("last_call", function()
  it("calls Claire back on Friday afternoon before she is lost", function()
    local state, scene = actions.last_call(at(30), 5, actions.LAST_CALL_HOUR)
    assert.equal("last_call", scene)
    assert.is_true(state.warned)
  end)

  it("waits for the afternoon on Friday morning", function()
    local _, scene = actions.last_call(at(30), 5, actions.LAST_CALL_HOUR - 1)
    assert.is_nil(scene)
  end)

  it("calls only once", function()
    local _, scene = actions.last_call(at(30, { warned = true }), 5, 18)
    assert.is_nil(scene)
  end)

  it("stays quiet on Friday's date night once she turned", function()
    local _, scene = actions.last_call(at(60, { fate = "turned" }), 5, 20)
    assert.is_nil(scene)
  end)

  it("stays quiet on any other day", function()
    local _, scene = actions.last_call(at(30), 4, 20)
    assert.is_nil(scene)
  end)
end)

describe("recall", function()
  it("remembers last week's devotion on Malenia's first Monday start", function()
    local state, scene = actions.recall(at(0, { last = "devoted" }))
    assert.equal("recalled_devoted", scene)
    assert.is_true(state.recalled)
  end)

  it("remembers only once", function()
    local _, scene = actions.recall(at(0, { last = "sealed", recalled = true }))
    assert.is_nil(scene)
  end)

  it("has nothing to remember on a first week", function()
    local _, scene = actions.recall(at(0))
    assert.is_nil(scene)
  end)
end)

describe("clock_scenes", function()
  it("brings nothing on an ordinary Wednesday", function()
    local _, scenes = actions.clock_scenes(at(20), 3, 12)
    assert.same({}, scenes)
  end)

  it("remembers last week first, then gives Friday's last call", function()
    local state, scenes = actions.clock_scenes(at(0, { last = "turned" }), 5, 16)
    assert.same({ "recalled_turned", "last_call" }, scenes)
    assert.is_true(state.recalled and state.warned)
  end)

  it("seals Inde's Saturday when she never turned", function()
    local state, scenes = actions.clock_scenes(at(30, { warned = true }), 6, 10)
    assert.same({ "sealed" }, scenes)
    assert.equal("sealed", state.fate)
  end)
end)

describe("stage", function()
  it("keeps her guarded on Monday morning", function()
    assert.equal("guarded", actions.stage(at(0), arc))
  end)

  it("lets her thaw once she starts to doubt", function()
    assert.equal("thawing", actions.stage(at(20), arc))
  end)

  it("turns her only through the scene, never by points alone", function()
    assert.equal("thawing", actions.stage(at(60), arc))
  end)

  it("makes her devoted at the end of the road", function()
    assert.equal("devoted", actions.stage(at(120, { fate = "turned", devoted = true }), arc))
  end)

  it("keeps a sealed week guarded whatever the points", function()
    assert.equal("guarded", actions.stage(at(40, { fate = "sealed" }), arc))
  end)
end)

describe("next_line", function()
  it("points Claire at the doubt line first", function()
    assert.equal(15, actions.next_line(at(0), arc))
  end)

  it("points at nothing once she is devoted", function()
    assert.is_nil(actions.next_line(at(120, { fate = "turned", devoted = true }), arc))
  end)
end)

describe("staged", function()
  local entry = {
    voice = "moonlit",
    stages = {
      guarded = { takes = { morning = { "What do you want?" } } },
      devoted = { takes = { morning = { "Morning, love." } } },
    },
  }

  it("speaks from the stage she is in, keeping the shared voice", function()
    local flat = assert(actions.staged(entry, "devoted"))
    assert.same({ "Morning, love." }, flat.takes.morning)
    assert.equal("moonlit", flat.voice)
  end)

  it("falls back to the first stage when hers has no table", function()
    assert.same({ "What do you want?" }, assert(actions.staged(entry, "thawing")).takes.morning)
  end)

  it("returns an entry without stages as it is", function()
    local plain = { takes = { morning = { "Morning, Inde." } } }
    assert.equal(plain, actions.staged(plain, "devoted"))
  end)
end)

describe("every_stage", function()
  it("lists each stage that has a table, in the arc's order", function()
    local entry = { stages = { devoted = {}, guarded = {} } }
    local names = vim.tbl_map(function(stage)
      return stage.stage
    end, actions.every_stage(entry))
    assert.same({ "guarded", "devoted" }, names)
  end)

  it("lists an entry without stages once", function()
    assert.equal(1, #actions.every_stage({ takes = {} }))
  end)
end)

describe("meter", function()
  it("counts Claire's approval toward the next line of her arc", function()
    assert.equal("14/15", actions.meter(at(14), arc))
  end)

  it("counts toward devotion once she turned", function()
    assert.equal("60/100", actions.meter(at(60, { fate = "turned", doubted = true }), arc))
  end)

  it("shows only the approval once Malenia is devoted", function()
    assert.equal("120", actions.meter(at(120, { fate = "turned", devoted = true }), arc))
  end)
end)

describe("head_start", function()
  local last_week = at(120, { week = "2026-11-30", fate = "turned", devoted = true })

  it("starts Claire's week halfway to doubt after a devoted one", function()
    local state = actions.current(last_week, week, role, arc)
    assert.equal(7, state.points)
    assert.equal(7, state.head_start)
  end)

  it("gives a smaller head start after a week that only turned", function()
    assert.equal(3, actions.head_start("turned", arc))
  end)

  it("starts from zero after a sealed week", function()
    local state = actions.current(at(9, { week = "2026-11-30", fate = "sealed" }), week, role, arc)
    assert.equal(0, state.points)
    assert.is_nil(state.head_start)
  end)

  it("gives no head start without an arc to measure it by", function()
    assert.equal(0, actions.current(last_week, week, role).points)
  end)

  it("never adds the head start again once the week is saved", function()
    local saved = at(30, { head_start = 7 })
    assert.equal(30, actions.current(saved, week, role, arc).points)
  end)
end)

describe("choices", function()
  local promise = { answer = "One more green build for Inde.", delta = 6, reply = "Go on, then." }
  local pry = { answer = "What does Wesker give you?", delta = -3, reply = "Not yours to ask." }
  local lore = { shadowfell = { guarded = { last_call = { promise, pry } } } }

  it("finds the answers Claire may give to the last call while she is guarded", function()
    assert.same({ promise, pry }, actions.choices_for(lore, "shadowfell", "guarded", "last_call"))
  end)

  it("finds no answers for a scene, stage or region that asks nothing", function()
    assert.is_nil(actions.choices_for(lore, "shadowfell", "thawing", "last_call"))
    assert.is_nil(actions.choices_for(lore, "shadowfell", "guarded", "doubting"))
    assert.is_nil(actions.choices_for(lore, "haligtree", "guarded", "last_call"))
    assert.is_nil(actions.choices_for(nil, "shadowfell", "guarded", "last_call"))
  end)

  it("moves her approval by the answer and keeps it", function()
    local state = actions.choose(at(10), "last_call", promise, 1)
    assert.equal(16, state.points)
    assert.same({ index = 1, answer = promise.answer, delta = 6 }, state.chose.last_call)
  end)

  it("takes only one answer to a scene each week", function()
    local state = actions.choose(at(10), "last_call", promise, 1)
    assert.is_false(actions.can_choose(state, "last_call"))
    assert.equal(16, actions.choose(state, "last_call", pry, 2).points)
  end)

  it("never sinks below the floor when Malenia pries", function()
    local state = actions.choose(at(actions.FLOOR), "last_call", pry, 2)
    assert.equal(actions.FLOOR, state.points)
  end)

  it("leaves the state it was given untouched", function()
    local state = at(10)
    actions.choose(state, "last_call", promise, 1)
    assert.equal(10, state.points)
    assert.is_true(actions.can_choose(state, "last_call"))
  end)
end)

describe("a question left open", function()
  local road = { doubt_at = 30, turn_at = 60, devoted_at = 90 }
  local list = { { answer = "Stay for the playlist.", delta = 3, reply = "One song." } }
  local lore = { haligtree = { thawing = { doubting = list, last_call = list } } }

  local function thawing(extra)
    return vim.tbl_extend("force", { points = 35, doubted = true }, extra or {})
  end

  it("waits for Claire's answer once Malenia asked", function()
    local scene, choices = actions.pending(thawing(), road, lore, "haligtree")
    assert.equal("doubting", scene)
    assert.same(list, choices)
  end)

  it("asks nothing before the scene plays", function()
    assert.is_nil(actions.pending({ points = 35 }, road, lore, "haligtree"))
  end)

  it("asks nothing once Claire answered or the week was sealed", function()
    local chose = { doubting = { index = 1 } }
    assert.is_nil(actions.pending(thawing({ chose = chose }), road, lore, "haligtree"))
    assert.is_nil(actions.pending(thawing({ fate = "sealed" }), road, lore, "haligtree"))
  end)

  it("finds the scene that just played even when an older one still waits", function()
    local state = thawing({ warned = true })
    assert.equal("last_call", (actions.pending(state, road, lore, "haligtree")))
    assert.equal("doubting", (actions.pending(state, road, lore, "haligtree", "doubting")))
  end)
end)

describe("the lore's choices", function()
  local lore = require("yggdrasil.franchise.actions").lore("elizabeth")

  it("answer only scenes of an arc, with a reply and no em dash", function()
    for region, stages in pairs(lore.choices) do
      assert.truthy((lore.script[region] or {}).arc, region)
      for stage, scenes in pairs(stages) do
        assert.truthy(vim.tbl_contains(actions.STAGES, stage), region .. "." .. stage)
        for scene, choices in pairs(scenes) do
          assert.truthy(vim.tbl_contains(actions.SCENES, scene), scene)
          for _, choice in ipairs(choices) do
            assert.equal("number", type(choice.delta))
            assert.truthy(#choice.answer > 0 and #choice.reply > 0)
            assert.is_nil((choice.answer .. choice.reply):find("—", 1, true))
          end
        end
      end
    end
  end)
end)
