local crown = require("yggdrasil.summon.actions.crown")
local aura = require("yggdrasil.summon.actions.aura")
local trail = require("yggdrasil.summon.actions.trail")
local quest = require("yggdrasil.summon.actions.quest")
local loot = require("yggdrasil.summon.actions.loot")
local forge = require("yggdrasil.summon.actions.forge")
local ritual = require("yggdrasil.summon.actions.ritual")
local summon = require("yggdrasil.summon.actions")

local glyphs = require("yggdrasil.franchise.actions").lore("elden_ring").claude.glyphs
local words = { idle = "At rest", thinking = "Pondering" }

describe("crown", function()
  it("fills Malenia's flask to what Claude has left", function()
    assert.equal("◆◆◆◇◇", crown.meter(0.6, glyphs.meter))
    assert.equal("◇◇◇◇◇", crown.meter(-1, glyphs.meter))
  end)

  it("shows the phase, the flask, the helpers and the tasks", function()
    local state = summon.initial()
    state.phase = "thinking"
    state.crew = 2
    state.status = { context = 0.2, model = "Opus", cost = 1.234 }
    state.todos = { { status = "completed" }, { status = "pending" } }
    local texts = vim.tbl_map(function(piece)
      return piece.text
    end, crown.pieces(state, { glyphs = glyphs, words = words }))
    assert.same({
      glyphs.modes.default .. " Pondering",
      glyphs.context .. " ◆◆◆◆◇",
      glyphs.crew .. " " .. glyphs.crew,
      "1/2",
      "Opus",
      "$1.23",
    }, texts)
  end)

  it("counts a crowd of helpers instead of drawing every one", function()
    local state = summon.initial()
    state.crew = 9
    local pieces = crown.pieces(state, { glyphs = glyphs, words = words })
    assert.equal(glyphs.crew .. " ×9", pieces[2].text)
  end)

  it("lights the tally first while Inde's scene rolls", function()
    local pieces = crown.pieces(summon.initial(), { glyphs = glyphs, words = words, tally = true })
    assert.equal("YggCrownTally", pieces[1].group)
  end)

  it("drops the cost before the phase when Claire's panel is narrow", function()
    local state = summon.initial()
    state.status = { model = "Opus", cost = 2 }
    local kept = crown.fit(crown.pieces(state, { glyphs = glyphs, words = words }), 14)
    assert.equal(1, #kept)
    assert.equal("YggCrownPhase", kept[1].group)
  end)

  it("escapes a percent so the winbar never reads it as an item", function()
    local bar = crown.render({ { text = "100%", group = "YggCrownDim" } })
    assert.truthy(bar:find("100%%", 1, true))
  end)

  it("drinks the flask down and fills it in one go", function()
    local frames = crown.compact_frames("estus", glyphs.meter, 3)
    assert.same({ "◆◆◆", "◆◆◇", "◆◇◇", "◇◇◇", "◆◆◆" }, frames)
  end)

  it("types the page back one key at a time at the typewriter", function()
    local frames = crown.compact_frames("typewriter", glyphs.meter, 2)
    assert.same({ "◆◆", "◆◇", "◇◇", "◆◇", "◆◆" }, frames)
  end)

  it("spins the reel through every frame before it threads anew", function()
    local frames = crown.compact_frames("reel", glyphs.meter, 3)
    assert.equal(6, #frames)
    assert.equal("◇◆◆", frames[1])
    assert.equal("◆◆◇", frames[3])
  end)
end)

describe("aura", function()
  local palette = {
    overlay0 = "#000000",
    yellow = "#FFFFFF",
    red = "#FF0000",
    peach = "#FF8800",
    green = "#00FF00",
    surface1 = "#111111",
    surface2 = "#222222",
    text = "#EEEEEE",
  }

  it("breathes from rest to the accent while Malenia's phantom thinks", function()
    assert.equal("#000000", aura.color("breath", "thinking", palette, 0))
    assert.equal("#FFFFFF", aura.color("breath", "thinking", palette, aura.BREATH_MS / 2))
  end)

  it("reads Danger on Claire's ECG while a command runs", function()
    assert.equal("#FF0000", aura.color("ecg", "running", palette, 500))
  end)

  it("settles on its color with motion stilled", function()
    assert.equal("#FFFFFF", aura.color("breath", "thinking", palette, nil))
  end)

  it("keeps moving only while there is something to watch", function()
    assert.is_true(aura.moves("breath", "thinking"))
    assert.is_false(aura.moves("breath", "idle"))
    assert.is_true(aura.moves("ecg", "waiting"))
  end)

  it("blinks hard, never fades, on the ECG", function()
    assert.equal(1, aura.blink(0, 700))
    assert.equal(0, aura.blink(400, 700))
  end)

  it("lights the tally only on stage while rolling", function()
    assert.is_true(aura.tally("stage_lights", "running"))
    assert.is_false(aura.tally("ecg", "running"))
  end)
end)

describe("trail", function()
  local letter = { "Dear Inde,", "", "Dinner at eight?", "Love, Malenia" }

  it("takes the lines from the patch Claude reported", function()
    local ranges = trail.ranges_for(letter, { ranges = { { start = 3, count = 2 } } })
    assert.same({ { first = 3, last = 4 } }, ranges)
  end)

  it("finds the replacement in the buffer when no patch came", function()
    local ranges = trail.ranges_for(letter, { texts = { "\nDinner at eight?\nLove, Malenia" } })
    assert.same({ { first = 3, last = 4 } }, ranges)
  end)

  it("keeps a range inside the buffer", function()
    local ranges = trail.ranges_for(letter, { ranges = { { start = 9, count = 4 } } })
    assert.same({ { first = 4, last = 4 } }, ranges)
  end)

  it("adds a mark once even when Claude edits the same spot twice", function()
    local marks = trail.add({}, "/note.md", { { first = 3, last = 3 } })
    marks = trail.add(marks, "/note.md", { { first = 3, last = 5 } })
    assert.same({ { file = "/note.md", first = 3, last = 5 } }, marks)
  end)

  it("warns before Claude edits a letter Claire has not saved", function()
    local event = { hook = "PreToolUse", tool = "Edit", file = "/letter.md" }
    assert.is_true(trail.collides(event, true))
    assert.is_false(trail.collides(event, false))
    assert.is_false(trail.collides({ hook = "PostToolUse", tool = "Edit", file = "/x" }, true))
  end)
end)

describe("quest", function()
  local function todos(...)
    return vim.tbl_map(function(status)
      return { status = status }
    end, { ... })
  end

  it("walks the boss on with every task Malenia's phantom planned", function()
    assert.same(
      { from = 3, to = 3, peak = 3 },
      quest.step(nil, todos("pending", "pending", "pending"))
    )
  end)

  it("lands a hit for each task done", function()
    local before = todos("completed", "pending", "pending")
    local after = todos("completed", "completed", "pending")
    assert.same({ from = 2, to = 1, peak = 3 }, quest.step(before, after))
  end)

  it("stays still when only the wording changed", function()
    local list = todos("pending", "in_progress")
    assert.is_nil(quest.step(list, todos("pending", "in_progress")))
  end)

  it("calls no boss for a single chore", function()
    assert.is_nil(quest.step(nil, todos("pending")))
  end)
end)

describe("loot", function()
  local w = {
    loot_files = "Rooms",
    loot_lines = "Lines",
    loot_tools = "Gear used",
    loot_crew = "Backup",
    loot_time = "Time",
  }

  it("says a long turn in minutes and seconds", function()
    assert.equal("45s", loot.duration(45000))
    assert.equal("2m 05s", loot.duration(125000))
  end)

  it("lists what Claire's partner did, leaving out what it did not", function()
    local rows = loot.rows({
      files = { "/a", "/b" },
      tools = { { name = "Edit", count = 4 }, { name = "Bash", count = 1 } },
      crew = 0,
      duration_ms = 61000,
    }, w, { added = 12, removed = 3 })
    assert.same({
      { label = "Rooms", value = "2" },
      { label = "Lines", value = "+12 −3" },
      { label = "Gear used", value = "Edit ×4, Bash ×1" },
      { label = "Time", value = "1m 01s" },
    }, rows)
  end)

  it("leaves the lines out when the turn reported none", function()
    local rows = loot.rows(
      { files = {}, tools = {}, crew = 0, duration_ms = 30000 },
      w,
      { added = 0, removed = 0 }
    )
    assert.same({ { label = "Time", value = "30s" } }, rows)
  end)

  it("lines every value up after the longest label", function()
    local out = loot.lines(
      { { label = "Time", value = "9s" }, { label = "Gear used", value = "x" } },
      {},
      3
    )
    assert.equal(" Time        9s ", out[1])
    assert.equal(" Gear used   x ", out[2])
  end)

  it("names a few files and counts the rest", function()
    local out = loot.lines({}, { "a", "b", "c" }, 2)
    assert.same({ "", "   a", "   b", "   +1" }, out)
  end)

  it("works out the turn's lines from the session totals", function()
    assert.same(
      { added = 5, removed = 1 },
      loot.delta({ lines_added = 10, lines_removed = 2 }, { lines_added = 15, lines_removed = 3 })
    )
    assert.is_nil(loot.delta(nil, {}))
  end)
end)

describe("forge", function()
  it("sends Inde's note as one paste so its newlines never submit it early", function()
    assert.equal(
      forge.PASTE_START .. "Plan our anniversary\n\nSomewhere quiet" .. forge.PASTE_END,
      forge.paste({ "Plan our anniversary", "", "Somewhere quiet", "", "" })
    )
    assert.is_nil(forge.paste({ "", "  " }))
  end)

  it("mentions the lines it was opened on", function()
    assert.equal("@letters/claire.md#L3-7", forge.mention("letters/claire.md", 7, 3))
    assert.equal("@letters/claire.md#L4", forge.mention("letters/claire.md", 4, 4))
    assert.equal("@letters/claire.md", forge.mention("letters/claire.md"))
    assert.is_nil(forge.mention("", 1, 2))
  end)

  it("strikes the typewriter only at the end of a word", function()
    assert.is_true(forge.strikes(" "))
    assert.is_false(forge.strikes("a"))
  end)
end)

describe("ritual", function()
  it("starts Claude in plan mode when Malenia wants to scout first", function()
    assert.equal("ClaudeCode --permission-mode plan", ritual.command("--permission-mode plan"))
    assert.equal("ClaudeCode", ritual.command(""))
  end)

  it("uncovers the panel as it opens and covers it as it leaves, never wider than it", function()
    assert.equal(60, ritual.covered_at(60, 0, true))
    assert.equal(0, ritual.covered_at(60, 1, true))
    assert.equal(30, ritual.covered_at(60, 0.5, false))
    assert.equal(60, ritual.covered_at(60, 1, false))
    assert.equal(60, ritual.covered_at(60, 1.2, false))
  end)

  it("offers every choice and layout in the franchise's words", function()
    local plain = require("yggdrasil.franchise.lines")
    assert.is_string(plain["summon.layout"])
    for _, choice in ipairs(ritual.CHOICES) do
      assert.is_string(plain[choice.key], choice.key)
    end
    for _, layout in ipairs(ritual.LAYOUTS) do
      for _, row in ipairs(ritual.layouts(layout)) do
        assert.is_string(plain[row.key], row.key)
      end
    end
  end)

  it("opens beside Claire's code until she saves the agent layout", function()
    assert.equal("copilot", ritual.layout(nil))
    assert.equal("copilot", ritual.layout("full screen please"))
    assert.equal("agent", ritual.layout("agent"))
  end)

  it("flips between copilot and agent", function()
    assert.equal("agent", ritual.flip("copilot"))
    assert.equal("copilot", ritual.flip("agent"))
  end)

  it("offers Malenia the layout she used last first, then the other", function()
    assert.same({
      { key = "summon.layout_agent", layout = "agent" },
      { key = "summon.layout_copilot", layout = "copilot" },
    }, ritual.layouts("agent"))
  end)
end)

describe("sprites", function()
  it("draws one for every way of summoning, every row the same width", function()
    local sprites = require("yggdrasil.summon.sprites")
    for _, way in ipairs({ "sign", "radio", "clapper" }) do
      local sprite = sprites[way]
      assert.is_table(sprite, way)
      for _, frame in ipairs(sprite.frames) do
        assert.equal(0, #frame % 2, way)
        for _, row in ipairs(frame) do
          assert.equal(#frame[1], #row, way)
          for letter in row:gmatch("[^.]") do
            assert.is_string(sprite.colors[letter], way .. " " .. letter)
          end
        end
      end
    end
  end)
end)
