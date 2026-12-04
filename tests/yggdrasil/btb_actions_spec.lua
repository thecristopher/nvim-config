local actions = require("yggdrasil.btb.actions")

describe("coach_of", function()
  it("makes Claire the coach on Raccoon City's day, by her persona", function()
    assert.are.equal("claire", actions.coach_of({ character = "Claire Redfield" }, "Resident Evil"))
    assert.are.equal("ada", actions.coach_of({ character = "Ada Wong" }, "Resident Evil"))
    assert.are.equal("malenia", actions.coach_of({ character = "Malenia" }, "Elden Ring"))
  end)

  it("hands btb Leon to summon on his region's day", function()
    assert.are.same(
      { id = "leon-s-kennedy", character = "Leon S. Kennedy", franchise = "Resident Evil" },
      actions.coach_of({ character = "Leon S. Kennedy" }, "Resident Evil")
    )
  end)

  it("makes Inde the coach in Malenia's role, bound to the learner", function()
    local inde = { played_by = "Inde Navarrete", bond = "his wife, cosplaying {character}" }
    assert.are.same({
      id = "inde-navarrete-malenia",
      character = "Malenia",
      franchise = "Inde",
      bond = "his wife, cosplaying Malenia",
    }, actions.coach_of({ character = "Malenia" }, "Inde", inde))
  end)

  it("tells btb who Triss really is when the region leaves a note", function()
    local inde = { played_by = "Inde Navarrete", bond = "his wife, cosplaying {character}" }
    local limgrave = { character = "Triss", coach_note = "Not Triss Merigold, his own Tarnished." }
    assert.are.equal(
      "his wife, cosplaying Triss Not Triss Merigold, his own Tarnished.",
      actions.coach_of(limgrave, "Inde", inde).bond
    )
  end)

  it("never mistakes a played role for the partner of the same name", function()
    local inde = { played_by = "Inde Navarrete", bond = "his wife" }
    assert.are.equal("inde-navarrete-ada", actions.coach_of({ character = "Ada" }, "Inde", inde).id)
  end)

  it("summons Leon as an ally when the lore names no player", function()
    assert.is_nil(
      actions.coach_of({ character = "Leon" }, "Resident Evil", { training = "x" }).bond
    )
  end)

  it("leaves the choice to btb when the region has nobody", function()
    assert.is_nil(actions.coach_of({}, "Elden Ring"))
    assert.is_nil(actions.coach_of(nil, "Elden Ring"))
  end)

  it("names every region's character as a persona btb can keep", function()
    assert.are.equal("mimic-tear", actions.persona_id("Mimic Tear"))
    for _, name in ipairs({ "resident_evil", "elden_ring" }) do
      for _, region in ipairs(require("yggdrasil.franchise.actions").lore(name).regions) do
        local id = actions.persona_id(region.character)
        assert.is_nil(id:find("[^a-z0-9%-]"), id)
        assert.is_nil(id:find("^%-") or id:find("%-$") or id:find("%-%-"), id)
      end
    end
  end)
end)

describe("sound_for", function()
  it("summons Malenia with the spirit calling bell, Claire with the HUD's own sound", function()
    assert.are.same({ "summon", "hud_open" }, actions.sound_for("coach_open"))
  end)

  it("stays quiet on a clean solve, the banner already sings", function()
    assert.is_nil(actions.sound_for("passed_clean"))
  end)

  it("answers Inde's second failed submit with the HUD's back sound, no comfort line", function()
    assert.are.same({ "hud_back" }, actions.sound_for("failed_again"))
  end)

  it("keeps the summon quiet while Claire is asking Inde if she is ready", function()
    assert.is_nil(actions.sound_for("coach_open", true))
  end)
end)

describe("hook_plays", function()
  it("plays Claire's failed moment through the hook", function()
    assert.is_true(actions.hook_plays("failed"))
  end)

  it("leaves the hint Inde bought to User BtbHint", function()
    assert.is_false(actions.hook_plays("hint"))
  end)
end)

describe("celebration", function()
  it("fells the enemy on a clean solve, names it and pays its XP in runes", function()
    local fanfare =
      actions.celebration({ ok = true, outcome = "clean", xp = 15, title = "Notas de amor" })
    assert.are.same(
      { banner = "felled", subtitle = "Notas de amor  ·  +15 XP", runes = 15 },
      fanfare
    )
  end)

  it("brings out the great banner with the level when Inde levels up", function()
    local fanfare = actions.celebration({ ok = true, outcome = "struggled", xp = 8, level_up = 1 })
    assert.are.equal("great", fanfare.banner)
    assert.are.equal("level 1 cleared  ·  +8 XP", fanfare.subtitle)
  end)

  it("still pays tribute when the title is missing", function()
    local fanfare = actions.celebration({ ok = true, outcome = "clean", xp = 15 })
    assert.are.equal("+15 XP", fanfare.subtitle)
  end)

  it("pays a struggled solve without a banner", function()
    assert.are.same(
      { banner = nil, subtitle = nil, runes = 6 },
      actions.celebration({ ok = true, outcome = "struggled", xp = 6 })
    )
  end)

  it("gives nothing for a failure or a redo", function()
    local nothing = { banner = nil, subtitle = nil, runes = 0 }
    assert.are.same(nothing, actions.celebration({ ok = false, xp = 0 }))
    assert.are.same(nothing, actions.celebration({ ok = true, redo = true, xp = 0 }))
  end)
end)

describe("solve_moment", function()
  local clean = { ok = true, outcome = "clean" }

  it("has Claire cheer Inde's first clean solve herself", function()
    assert.are.same({ "solved", 1 }, { actions.solve_moment(clean, 0) })
  end)

  it("has Claire count the second and third clean solves in a row", function()
    assert.are.same({ "solved_twice", 2 }, { actions.solve_moment(clean, 1) })
    assert.are.same({ "solved_thrice", 3 }, { actions.solve_moment(clean, 2) })
  end)

  it("has Claire cheer every solve past the third", function()
    assert.are.same({ "solved", 4 }, { actions.solve_moment(clean, 3) })
  end)

  it("closes Inde's lesson when the pass ends the day, and keeps counting", function()
    local day = { ok = true, outcome = "clean", day = { rank = "A" } }
    assert.are.same({ "lesson_done", 3 }, { actions.solve_moment(day, 2) })
  end)

  it("has Claire answer a failed submit and keep the run, the pass decides", function()
    assert.are.same({ "solve_failed", 2 }, { actions.solve_moment({ ok = false }, 2) })
  end)

  it("lets Leon count a clean pass that came after one failed submit", function()
    local run = select(2, actions.solve_moment({ ok = false }, 1))
    assert.are.same({ "solved_twice", 2 }, { actions.solve_moment(clean, run) })
  end)

  it("breaks the run on a pass with hints, quietly", function()
    assert.are.same({ nil, 0 }, { actions.solve_moment({ ok = true, outcome = "hinted" }, 2) })
  end)

  it("lets a redo neither count nor break Malenia's run", function()
    assert.are.same({ nil, 2 }, { actions.solve_moment({ ok = true, redo = true }, 2) })
  end)
end)

describe("saved_streak", function()
  it("brings back Magik's run from earlier today", function()
    assert.are.equal(2, actions.saved_streak("2026-11-24 2", "2026-11-24"))
  end)

  it("starts Claire's run over on a new day", function()
    assert.are.equal(0, actions.saved_streak("2026-11-23 3", "2026-11-24"))
  end)

  it("starts from zero when Inde has no run saved", function()
    assert.are.equal(0, actions.saved_streak(nil, "2026-11-24"))
    assert.are.equal(0, actions.saved_streak("garbage", "2026-11-24"))
  end)
end)

describe("portrait_file", function()
  it("finds Claire's portrait among the config's portraits", function()
    local file = actions.portrait_file("/config", { portrait = "claire.jpg" })
    assert.are.equal("/config/images/portraits/claire.jpg", file)
  end)

  it("draws Leon from his region when the summoned coach brings no portrait", function()
    local file = actions.portrait_file("/config", { name = "Leon" }, { portrait = "leon.jpg" })
    assert.are.equal("/config/images/portraits/leon.jpg", file)
  end)

  it("has nothing to draw for a coach without a portrait", function()
    assert.is_nil(actions.portrait_file("/config", { name = "Melina" }))
  end)
end)

describe("hud lessons", function()
  local love_note =
    { id = "node/love-note", title = "Love note", level = 1, concepts = { "closures" } }

  local function lesson(fields)
    return vim.tbl_extend("force", love_note, { lesson = "/btb/lesson.md" }, fields)
  end

  it("reads a lesson with its state, level and concepts", function()
    local fields = actions.hud_fields(lesson({ state = "solved" }))
    assert.are.same({ icon = "✓", name = "Love note", count = 1, desc = "closures" }, fields)
  end)

  it("shows only what was fought, the newest solve first", function()
    local entries = {
      lesson({ id = "a", state = "solved", solvedAt = "2026-10-20" }),
      lesson({ id = "b", state = "new" }),
      lesson({ id = "c", state = "mastered", solvedAt = "2026-10-26" }),
    }
    local ids = vim.tbl_map(function(entry)
      return entry.id
    end, actions.hud_lessons(entries, 5))
    assert.are.same({ "c", "a" }, ids)
  end)

  it("keeps the HUD to the limit it asks for", function()
    local entries = {
      lesson({ id = "a", state = "solved" }),
      lesson({ id = "b", state = "solved" }),
    }
    assert.are.equal(1, #actions.hud_lessons(entries, 1))
  end)
end)

describe("portrait_anchor", function()
  it("fills a stage window shaped like Claire's portrait", function()
    assert.are.same({ row = 0, col = 0, width = 33, height = 20 }, actions.portrait_anchor(33, 20))
  end)

  it("centers Malenia in a narrow window instead of stretching her", function()
    assert.are.same({ row = 5, col = 0, width = 16, height = 10 }, actions.portrait_anchor(16, 20))
  end)

  it("centers Inde's coach in a short, wide window", function()
    assert.are.same({ row = 0, col = 4, width = 16, height = 10 }, actions.portrait_anchor(24, 10))
  end)
end)

describe("ahead_text", function()
  it("shows Claire forging the next exercise", function()
    local text = actions.ahead_text({ step = "forge", label = "Forjando el siguiente" })
    assert.are.equal("󰈸 Forjando el siguiente", text)
  end)

  it("keeps the icon when btb sends no label", function()
    assert.are.equal("󰭹", actions.ahead_text({ step = "brief" }))
  end)

  it("goes away once the work is done, failed or never started", function()
    assert.are.equal("", actions.ahead_text({ step = "done" }))
    assert.are.equal("", actions.ahead_text({ step = "failed", error = "Wesker" }))
    assert.are.equal("", actions.ahead_text(nil))
  end)
end)

describe("day_status", function()
  it("counts what Claire still has to fight today", function()
    local today = {
      streak = 6,
      queue = {
        { id = "node/love-note", done = true, review = false },
        { id = nil, slot = true, done = false, review = false },
        { id = "react/playlist", done = false, review = true },
      },
    }
    assert.same({ new = 1, reviews = 1, streak = 6, done = false }, actions.day_status(today))
  end)

  it("knows Malenia is done once nothing is pending", function()
    local today = { streak = 2, queue = { { id = "py/haligtree", done = true } } }
    assert.is_true(actions.day_status(today).done)
  end)

  it("says nothing until btb answers", function()
    assert.is_nil(actions.day_status({ error = "no node" }))
  end)
end)

describe("day_line", function()
  it("reads what is left and the streak", function()
    local line = actions.day_line({ new = 2, reviews = 1, streak = 6, done = false })
    assert.equal("2 new · 1 review · streak 6", line)
  end)

  it("celebrates a finished day", function()
    assert.equal(
      "Done for today ✓ · streak 3",
      actions.day_line({ new = 0, reviews = 0, streak = 3, done = true })
    )
  end)

  it("leaves the streak out on Inde's first day", function()
    assert.equal("2 reviews", actions.day_line({ new = 0, reviews = 2, streak = 0, done = false }))
  end)
end)

describe("day_rank", function()
  local flawless = { solved = 2, clean = 2, skipped = 0, hints = 0, xp = 40, goal = 40 }

  it("gives Malenia an S for a flawless day at the goal", function()
    assert.equal("S", actions.day_rank(flawless))
  end)

  it("drops Claire to an A when a hint was needed", function()
    assert.equal("A", actions.day_rank(vim.tbl_extend("force", flawless, { hints = 1 })))
  end)

  it("gives a B when half the fights were clean", function()
    local day = { solved = 2, clean = 1, skipped = 0, hints = 2, xp = 20, goal = 40 }
    assert.equal("B", actions.day_rank(day))
  end)

  it("gives a D when skips outweigh the solves", function()
    local day = { solved = 1, clean = 0, skipped = 2, hints = 3, xp = 4, goal = 40 }
    assert.equal("D", actions.day_rank(day))
  end)
end)

describe("celebration at the end of the day", function()
  it("closes Inde's day with the great banner and its rank", function()
    local day = { solved = 2, clean = 2, skipped = 0, hints = 0, xp = 40, goal = 40 }
    local fanfare = actions.celebration({
      ok = true,
      outcome = "clean",
      xp = 15,
      title = "Aniversario",
      day = day,
    })
    assert.equal("great", fanfare.banner)
    assert.equal("day cleared  ·  rank S  ·  Aniversario  ·  +15 XP", fanfare.subtitle)
  end)
end)

describe("path_map", function()
  local status = {
    tracks = {
      {
        id = "node",
        title = "Node",
        drawn = true,
        current = 2,
        levels = {
          { level = 1, title = "Basics", clean = 4, target = 4, done = true },
          {
            level = 2,
            title = "Closures",
            clean = 1,
            target = 3,
            done = false,
            items = {
              { id = "closures", title = "Closures: funciones que recuerdan", standing = "owned" },
              { id = "recursion", title = "Recursión con caso base", standing = "weak" },
              { id = "immutability", title = "No mutar los datos que recibes", standing = "new" },
            },
          },
          { level = 3, title = "Async", clean = 0, target = 4, done = false },
        },
      },
      { id = "llm", title = "LLM", drawn = false, locked = { after = "python" }, levels = {} },
    },
  }

  it("draws Claire's Node path as a chain, cleared, current and ahead", function()
    local lines = actions.path_map(status)
    assert.equal(" Node", lines[1])
    assert.equal("   ◆━━◈━━◇", lines[2])
    assert.equal("   level 2 · Closures · 1/3 owned", lines[3])
  end)

  it("lists the concepts of Claire's current level with where Inde stands on each", function()
    local lines = actions.path_map(status)
    assert.equal("     ■ Closures: funciones que recuerdan", lines[4])
    assert.equal("     □ Recursión con caso base", lines[5])
    assert.equal("     · No mutar los datos que recibes", lines[6])
  end)

  it("lights each node with its state", function()
    local _, marks = actions.path_map(status)
    local groups = vim.tbl_map(function(mark)
      return mark.group
    end, marks)
    assert.same({
      "Title",
      "YggMapCleared",
      "DiagnosticWarn",
      "Comment",
      "YggMapCleared",
      "YggMapLeft",
      "Comment",
      "Title",
    }, groups)
  end)

  it("keeps a locked track out of Malenia's map but names it", function()
    local lines = actions.path_map(status)
    assert.equal(" LLM", lines[8])
    assert.equal("   locked for now", lines[9])
  end)
end)

describe("onsite_name", function()
  it("puts the franchise's word for the onsite beside the boss", function()
    assert.equal(
      "Nemesis T-Type  ·  Final Exam",
      actions.onsite_name("Nemesis T-Type", { onsite = "Final Exam" })
    )
  end)
end)

describe("hint_offer", function()
  local coach = { hint = "What are ya buyin'? A hint for %d XP" }

  it("quotes Claire the price of the next hint", function()
    assert.equal(
      "What are ya buyin'? A hint for 3 XP",
      actions.hint_offer(coach, { hints_left = 2, cost = 3 })
    )
  end)

  it("sells nothing once the hints run out", function()
    assert.is_nil(actions.hint_offer(coach, { hints_left = 0, cost = 3 }))
  end)

  it("still sells Inde the hint aimed at her mistake after the general ones run out", function()
    assert.equal(
      "What are ya buyin'? A hint for 3 XP",
      actions.hint_offer(coach, { hints_left = 0, cost = 3, nudge_ready = true })
    )
  end)
end)

describe("concept_map", function()
  local concepts = {
    {
      track = "node",
      concept = "recursion",
      clean = 0,
      struggled = 1,
      skipped = 1,
      standing = "weak",
    },
    {
      track = "node",
      concept = "closures",
      clean = 3,
      struggled = 0,
      skipped = 0,
      standing = "owned",
    },
    {
      track = "react",
      concept = "state",
      clean = 1,
      struggled = 0,
      skipped = 0,
      standing = "learning",
    },
  }

  it("draws Malenia's concepts as rooms under their track", function()
    local lines = actions.concept_map(concepts)
    assert.same({
      " node",
      " □ recursion  ✓0  ✗2",
      " ■ closures   ✓3  ✗0",
      "",
      " react",
      " ▣ state      ✓1  ✗0",
    }, lines)
  end)

  it("paints the costly rooms red and the owned ones blue", function()
    local _, marks = actions.concept_map(concepts)
    assert.equal("YggMapLeft", marks[2].group)
    assert.equal("YggMapCleared", marks[3].group)
  end)

  it("remembers the track of every room so Enter opens the right library", function()
    local _, _, tracks = actions.concept_map(concepts)
    assert.equal("node", tracks[2])
    assert.equal("react", tracks[6])
    assert.is_nil(tracks[1])
  end)
end)

describe("function_names", function()
  local function item(kind, label, extra)
    return vim.tbl_extend("force", { kind = kind, label = label }, extra or {})
  end

  it("offers Claire's function and method names and drops everything else", function()
    local kept = actions.function_names({
      item(3, "sendLoveNote"),
      item(2, "playlist"),
      item(6, "anniversary"),
      item(15, "date night"),
    })
    assert.are.same(
      { "sendLoveNote", "playlist" },
      vim.tbl_map(function(entry)
        return entry.label
      end, kept)
    )
  end)

  it("inserts Malenia's function bare, without the arguments snippet", function()
    local kept = actions.function_names({
      item(3, "bloom(petals)", {
        insertTextFormat = 2,
        textEdit = { newText = "bloom(${1:petals})" },
        additionalTextEdits = { { newText = "local bloom = require('haligtree')" } },
      }),
    })
    assert.are.equal("bloom", kept[1].textEdit.newText)
    assert.are.equal("bloom", kept[1].insertText)
    assert.are.equal(1, kept[1].insertTextFormat)
    assert.is_nil(kept[1].additionalTextEdits)
  end)

  it("reads the name from filterText when Inde's server gives one", function()
    local kept =
      actions.function_names({ item(2, "toString() string", { filterText = "toString" }) })
    assert.are.equal("toString", kept[1].insertText)
  end)

  it("leaves nothing to offer when Leon's list is empty", function()
    assert.are.same({}, actions.function_names(nil))
  end)
end)

describe("fight_name", function()
  local coach = { onsite = "Onsite Trial", training = "Sparring" }

  it("names the region's boss on the final level of Malenia's path", function()
    assert.equal(
      "Malenia  ·  Onsite Trial",
      actions.fight_name({ onsite = true }, "Malenia", coach)
    )
  end)

  it("names any other fight after the exercise itself", function()
    assert.equal("Two sum", actions.fight_name({ title = "Two sum" }, "Malenia", coach))
  end)

  it("cuts a long title so it fits over the bar", function()
    local title = "Group Inde's anniversary playlist by the month each song was added"
    local name = actions.fight_name({ title = title }, "Malenia", coach)
    assert.equal(actions.TITLE_MAX, vim.fn.strchars(name))
    assert.truthy(name:find("…", 1, true))
  end)

  it("falls back on the drills' name when the plugin sent no title", function()
    assert.equal("Sparring", actions.fight_name({}, "Malenia", coach))
  end)
end)

describe("intro", function()
  local coach = { onsite = "Onsite Trial" }

  it("opens Claire's exercise on its title, with its track and level under it", function()
    assert.same(
      { text = "Hash maps", subtitle = "node  ·  level 3" },
      actions.intro({ title = "Hash maps", track = "node", level = 3 }, coach)
    )
  end)

  it("marks the boss fight on the final level", function()
    local intro = assert(
      actions.intro({ title = "LRU cache", track = "node", level = 14, onsite = true }, coach)
    )
    assert.equal("Onsite Trial  ·  node  ·  level 14", intro.subtitle)
  end)

  it("keeps a redo quiet, it races its own ghost", function()
    assert.is_nil(actions.intro({ title = "Hash maps", redo = true }, coach))
  end)

  it("stays quiet for a buffer the plugin did not name", function()
    assert.is_nil(actions.intro({}, coach))
  end)
end)
