local actions = require("yggdrasil.franchise.actions")
local themes = require("yggdrasil.themes.actions")

-- the roles that carry the code, and the tints it sits on while you read or write it
local CODE_ROLES = { "keyword", "function", "type", "string", "constant", "property" }
local CODE_BACKGROUNDS = {
  "cursorline",
  "cursorline_insert",
  "visual",
  "diag_error_bg",
  "diff_add",
  "diff_change",
  "diff_text",
}

local SLOTS = {
  "base",
  "mantle",
  "crust",
  "surface0",
  "surface1",
  "surface2",
  "overlay0",
  "overlay1",
  "overlay2",
  "subtext0",
  "subtext1",
  "text",
  "yellow",
  "peach",
  "green",
  "teal",
  "lavender",
  "mauve",
  "red",
  "maroon",
  "rosewater",
  "flamingo",
  "blue",
  "sapphire",
  "sky",
  "pink",
}

local BANNERS = { "felled", "great", "died", "grace", "cleansed" }

local WORDS = {
  "traveler",
  "hub",
  "sites",
  "site",
  "sites_found",
  "no_sites",
  "rise",
  "choose_region",
  "region_prompt",
  "phantom",
  "past_self",
  "salute",
  "motion_on",
  "motion_off",
}

-- Claire and Inde's first date, and the day after
-- Valentine's Day 2026 is a Saturday, the Sunday after closes its week and the Monday opens the next
local valentines = { year = 2026, month = 2, day = 14 }
local sunday_after = { year = 2026, month = 2, day = 15 }
local monday_after = { year = 2026, month = 2, day = 16 }

describe("resolve", function()
  it("keeps a franchise that exists", function()
    assert.equal("resident_evil", actions.resolve("resident_evil"))
  end)

  it("falls back to Elden Ring for one it does not know", function()
    assert.equal("elden_ring", actions.resolve("silent_hill"))
  end)

  it("falls back to Elden Ring when nothing was asked for", function()
    assert.equal("elden_ring", actions.resolve(nil))
  end)
end)

describe("of_the_week", function()
  it("keeps Claire and Inde in the same world all Valentine's weekend", function()
    assert.equal(actions.of_the_week(valentines), actions.of_the_week(sunday_after))
  end)

  it("moves to the next franchise on Monday", function()
    assert.are_not.equal(actions.of_the_week(sunday_after), actions.of_the_week(monday_after))
  end)

  it("rolls over the new year without skipping a day", function()
    local new_years_eve = actions.day_number({ year = 2026, month = 12, day = 31 })
    assert.equal(new_years_eve + 1, actions.day_number({ year = 2027, month = 1, day = 1 }))
  end)
end)

describe("week_number", function()
  it("starts a new week on Monday", function()
    assert.equal(actions.week_number(sunday_after) + 1, actions.week_number(monday_after))
  end)

  it("keeps Saturday and Sunday in one week", function()
    assert.equal(actions.week_number(valentines), actions.week_number(sunday_after))
  end)
end)

describe("week_of", function()
  it("names the Monday before Malenia's Valentine's date", function()
    assert.equal("2026-02-09", actions.week_of(valentines))
  end)

  it("names Monday itself on a Monday", function()
    assert.equal("2026-02-16", actions.week_of(monday_after))
  end)

  it("reaches back across the new year", function()
    assert.equal("2026-12-28", actions.week_of({ year = 2027, month = 1, day = 1 }))
  end)
end)

describe("choice_for", function()
  it("keeps what Malenia chose for this week", function()
    assert.equal(
      "resident_evil",
      actions.choice_for(actions.encode_choice("2026-10-19", "resident_evil"), "2026-10-19")
    )
  end)

  it("forgets last week's choice", function()
    assert.is_nil(actions.choice_for("2026-10-12 resident_evil", "2026-10-19"))
  end)

  it("ignores a franchise it does not know", function()
    assert.is_nil(actions.choice_for("2026-10-19 silent_hill", "2026-10-19"))
  end)

  it("ignores an empty state file", function()
    assert.is_nil(actions.choice_for(nil, "2026-10-19"))
  end)
end)

describe("region borders", function()
  it("rejects a border nvim-ufo cannot display", function()
    local lore = vim.deepcopy(actions.lore("elden_ring"))
    local region = lore.regions[1]
    region.skin = region.skin or {}
    region.skin.border = "bold"

    local problems = require("yggdrasil.franchise.actions.validate").problems(lore)
    assert.is_true(
      vim.tbl_contains(
        problems,
        region.name
          .. ".skin.border is bold, it must be one of rounded, double, single, solid, shadow, none"
      )
    )
  end)
end)

for _, name in ipairs(actions.all_names()) do
  local lore = actions.lore(name)

  describe(lore.title, function()
    it("names itself after its file", function()
      assert.equal(name, lore.name)
    end)

    it("passes every check :checkhealth runs, portraits included", function()
      local function on_disk(file)
        return vim.fn.filereadable(vim.fn.getcwd() .. "/images/portraits/" .. file) == 1
      end
      assert.same({}, require("yggdrasil.franchise.actions.validate").problems(lore, on_disk))
    end)

    it("picks a version of every mechanic", function()
      for _, mechanic in ipairs({ "travel", "boss", "status", "rest", "summon", "context", "aura" }) do
        assert.is_truthy(lore.mechanics[mechanic], mechanic)
      end
      assert.is_boolean(lore.mechanics.ranking)
    end)

    it("names its currency and what you drop when you die", function()
      assert.is_truthy(lore.currency.glyph)
      assert.is_truthy(lore.currency.stain)
    end)

    it("writes every banner", function()
      for _, kind in ipairs(BANNERS) do
        assert.is_truthy(lore.banners[kind], kind)
      end
    end)

    it("says every word the config needs", function()
      for _, word in ipairs(WORDS) do
        assert.is_truthy(lore.words[word], word)
      end
    end)

    it("leaves a blank in every message template", function()
      for _, template in ipairs(lore.message_templates) do
        assert.is_truthy(template:find("%s", 1, true), template)
      end
    end)

    it("brings hub messages, places and item categories", function()
      assert.is_true(#lore.hub_messages > 0)
      assert.is_true(#lore.places > 0)
      assert.is_true(#lore.item_categories > 0)
    end)

    it("never lets two regions share an accent", function()
      local seen = {}
      for _, region in ipairs(lore.regions) do
        assert.is_nil(seen[region.palette.yellow], region.name)
        seen[region.palette.yellow] = true
      end
    end)

    for _, region in ipairs(lore.regions) do
      local p = region.palette

      it(("keeps %s's portrait on disk"):format(region.title), function()
        assert.equal(
          1,
          vim.fn.filereadable(vim.fn.getcwd() .. "/images/portraits/" .. region.portrait),
          region.portrait
        )
      end)

      it(("gives %s a champion, a portrait, a boss and a sky"):format(region.title), function()
        assert.is_truthy(region.character)
        assert.is_truthy(region.portrait:match("%.jpg$"))
        assert.is_truthy(lore.bosses[region.name])
        assert.is_truthy(lore.weather[region.name])
      end)

      it(("fills every catppuccin slot in %s"):format(region.title), function()
        for _, slot in ipairs(SLOTS) do
          assert.is_truthy((p[slot] or ""):match("^#%x%x%x%x%x%x$"), slot)
        end
      end)

      it(("keeps errors and the accent apart in %s"):format(region.title), function()
        assert.are_not.equal(p.yellow, p.red)
      end)

      it(("draws a separator in %s that reads clearly"):format(region.title), function()
        assert.is_true(themes.contrast(themes.derive(p).separator, p.base) >= 2.0)
      end)

      it(
        ("lifts %s's panels enough to see but not enough to glare"):format(region.title),
        function()
          local ratio = themes.contrast(themes.derive(p).panel, p.base)
          assert.is_true(ratio >= 1.07 and ratio < 1.15)
        end
      )

      for slot, floor in pairs(themes.SLOT_FLOORS) do
        it(("keeps %s's %s readable"):format(region.title, slot), function()
          assert.is_true(themes.slot_contrast(p, slot) >= floor)
        end)
      end

      it(("lets %s's comments read on the insert cursor line"):format(region.title), function()
        local tints = themes.derive(p)
        assert.is_true(
          themes.contrast(tints.comment, tints.cursorline_insert) >= themes.COMMENT_CONTRAST
        )
      end)

      it(("keeps %s's comments quieter than the parameters"):format(region.title), function()
        local comment = themes.contrast(themes.derive(p).comment, p.base)
        assert.is_true(comment < themes.contrast(p.subtext0, p.base))
      end)

      for _, phase in ipairs(themes.phase_names()) do
        local lit = themes.daylight(region, themes.phase_named(phase) --[[@as table]]).palette
        local painted = themes.syntax(lit, (lore.skin or {}).syntax)
        local tints = themes.derive(lit)

        it(("keeps every %s slot over its floor at %s"):format(region.title, phase), function()
          for slot, floor in pairs(themes.SLOT_FLOORS) do
            local ratio = themes.slot_contrast(lit, slot)
            assert.is_true(ratio >= floor, ("%s: %.2f"):format(slot, ratio))
          end
        end)

        it(("sets %s's functions apart from the text at %s"):format(region.title, phase), function()
          local fn = painted["function"]
          assert.is_true(not themes.muted(fn.fg) or #fn.style > 0, fn.fg)
        end)

        it(("keeps %s's code readable at %s on every tint"):format(region.title, phase), function()
          for _, role in ipairs(CODE_ROLES) do
            for _, background in ipairs(CODE_BACKGROUNDS) do
              local ratio = themes.contrast(painted[role].fg, tints[background])
              assert.is_true(ratio >= 4.5, ("%s on %s: %.2f"):format(role, background, ratio))
            end
          end
        end)

        it(("lets %s's comments read at %s"):format(region.title, phase), function()
          for _, background in ipairs({ "cursorline", "cursorline_insert", "diag_error_bg" }) do
            local ratio = themes.contrast(tints.comment, tints[background])
            assert.is_true(ratio >= themes.COMMENT_CONTRAST, background)
          end
          for _, background in ipairs({ "visual", "diff_add", "diff_change", "diff_text" }) do
            local ratio = themes.contrast(tints.comment, tints[background])
            assert.is_true(ratio >= 3.5, ("%s: %.2f"):format(background, ratio))
          end
        end)

        it(
          ("keeps %s's comments quieter than the parameters at %s"):format(region.title, phase),
          function()
            assert.is_true(
              themes.contrast(tints.comment, lit.base) < themes.contrast(lit.subtext0, lit.base)
            )
          end
        )
      end
    end
  end)
end

describe("resident evil", function()
  before_each(function()
    vim.g.yggdrasil_franchise = "resident_evil"
  end)
  after_each(function()
    vim.g.yggdrasil_franchise = "elden_ring"
  end)

  it("sends Claire into Raccoon City first", function()
    assert.equal("Claire Redfield", themes.resolve(nil).character)
  end)

  it("lets Nemesis stalk Raccoon City", function()
    assert.equal("Nemesis T-Type", require("yggdrasil.boss.actions").boss_for("raccoon_city"))
  end)

  it("falls back to Nemesis where an Elden Ring boss used to stand", function()
    assert.equal("Nemesis T-Type", require("yggdrasil.boss.actions").boss_for("haligtree"))
  end)

  it("announces death the way the mansion does", function()
    assert.equal("YOU ARE DEAD", require("yggdrasil.banner.actions").kind("died").text)
  end)

  it("files Inde's tests under Umbrella's testing facility", function()
    assert.equal(
      "Umbrella Testing Facility",
      require("yggdrasil.zones.actions").zone_name("tests/core")
    )
  end)

  it("calls a function a weapon in the attaché case", function()
    assert.equal("Weapon", require("yggdrasil.dive.actions").item_category({ "function.call" }))
  end)

  it("names Leon in the files he left behind", function()
    local phantom = require("yggdrasil.phantom.actions").describe(
      { author = "Leon Kennedy", sha = "4f9c2a1", time = 0, summary = "love note for Ada" },
      "other",
      60
    )
    assert.equal("Files left by Leon Kennedy", phantom.title)
  end)

  it("lets Jill rest in a safe room", function()
    local layout = require("yggdrasil.rest.actions").layout(80, 24, "Spencer Mansion")
    assert.equal("S A F E   R O O M", layout[2].text)
  end)
end)

describe("plays", function()
  local claire = { name = "claire", opt_in = true }

  it("plays a franchise that never asked for an opt in", function()
    assert.is_true(actions.plays({ name = "elden_ring" }, nil))
  end)

  it("keeps Claire's franchise out until someone opts in", function()
    assert.is_false(actions.plays(claire, { "elden_ring" }))
  end)

  it("plays Claire's franchise once Inde opts in", function()
    assert.is_true(actions.plays(claire, { "claire" }))
  end)
end)

describe("opt in", function()
  after_each(function()
    vim.g.yggdrasil_opt_in = nil
    actions.rediscover()
  end)

  it("leaves Elizabeth out of the rotation when nobody opted in", function()
    vim.g.yggdrasil_opt_in = nil
    actions.rediscover()
    assert.is_false(vim.tbl_contains(actions.names(), "elizabeth"))
    assert.is_true(vim.tbl_contains(actions.all_names(), "elizabeth"))
  end)

  it("brings Elizabeth into the rotation for the one who opted in", function()
    vim.g.yggdrasil_opt_in = { "elizabeth" }
    actions.rediscover()
    assert.is_true(vim.tbl_contains(actions.names(), "elizabeth"))
  end)

  it("never resolves to Elizabeth for someone who did not opt in", function()
    vim.g.yggdrasil_opt_in = nil
    actions.rediscover()
    assert.equal(actions.DEFAULT, actions.resolve("elizabeth"))
  end)

  it("still loads her lore by name for checkhealth", function()
    assert.equal("elizabeth", actions.lore("elizabeth").name)
  end)
end)

describe("names", function()
  it("finds every franchise folder, Elden Ring and Resident Evil included", function()
    local names = actions.names()
    assert.is_truthy(vim.tbl_contains(names, "elden_ring"))
    assert.is_truthy(vim.tbl_contains(names, "resident_evil"))
  end)

  it("never mistakes the template for a franchise", function()
    assert.is_false(vim.tbl_contains(actions.names(), "template"))
  end)
end)

describe("of_the_week with a third franchise", function()
  it("rotates through every name it is given, one per week", function()
    local seen = {}
    for _, day in ipairs({ 2, 9, 16 }) do
      seen[actions.of_the_week(
        { year = 2026, month = 3, day = day },
        { "elden_ring", "resident_evil", "silent_hill" }
      )] =
        true
    end
    assert.equal(3, vim.tbl_count(seen))
  end)
end)

describe("slug", function()
  it("turns Inde's favorite into a folder name", function()
    assert.equal("silent_hill", actions.slug("Silent Hill"))
  end)

  it("drops punctuation and extra spaces", function()
    assert.equal("devil_may_cry_5", actions.slug("  Devil May Cry: 5! "))
  end)

  it("refuses a name with nothing usable in it", function()
    assert.is_nil(actions.slug("  !!  "))
  end)
end)

describe("title", function()
  it("turns a folder name back into a title", function()
    assert.equal("Silent Hill", actions.title("silent_hill"))
  end)
end)

describe("fill_template", function()
  it("names the new franchise everywhere the template leaves a blank", function()
    local filled = actions.fill_template(
      'name = "__name__", title = "__title__", require("yggdrasil.franchise.lore.__name__.skin")',
      "silent_hill"
    )
    assert.equal(
      'name = "silent_hill", title = "Silent Hill", require("yggdrasil.franchise.lore.silent_hill.skin")',
      filled
    )
  end)
end)

describe("fill", function()
  it("writes Claire's name into her line", function()
    assert.equal(
      "Claire types your commit",
      actions.fill("{character} types your commit", { character = "Claire" })
    )
  end)

  it("leaves a hole it has no value for", function()
    assert.equal("Pushing {branch}", actions.fill("Pushing {branch}", {}))
  end)
end)

describe("line", function()
  local defaults = { ["commit.ready"] = "Draft ready", ["commit.drafting"] = "Drafting…" }

  it("says the franchise's own words when it has them", function()
    local lines = { ["commit.ready"] = "Lines ready for Inde" }
    assert.equal("Lines ready for Inde", actions.line(lines, defaults, "commit.ready"))
  end)

  it("falls back to the plain line when the franchise has none", function()
    assert.equal("Draft ready", actions.line({}, defaults, "commit.ready"))
  end)

  it("picks one of several lines by the roll", function()
    local lines = { ["commit.drafting"] = { "Malenia writes…", "Claire types…" } }
    assert.equal("Malenia writes…", actions.line(lines, defaults, "commit.drafting", nil, 0))
    assert.equal("Claire types…", actions.line(lines, defaults, "commit.drafting", nil, 0.99))
  end)

  it("fills the holes of the line it picks", function()
    local lines = { ["pr.pushing"] = "Sending '{branch}' to the studio…" }
    local said = actions.line(lines, defaults, "pr.pushing", { branch = "anniversary" })
    assert.equal("Sending 'anniversary' to the studio…", said)
  end)
end)

describe("every franchise's lines", function()
  for _, name in ipairs(actions.all_names()) do
    it(("gives %s every line in its own words, with no em dash"):format(name), function()
      local lines = actions.lore(name).lines
      for key in pairs(require("yggdrasil.franchise.lines")) do
        local line = lines[key]
        assert.is_truthy(line, key)
        for _, text in ipairs(type(line) == "table" and line or { line }) do
          assert.is_falsy(text:find("—", 1, true), key)
        end
      end
    end)
  end
end)

describe("rotation_of_the_week", function()
  local rotation = { "elizabeth/moonrise_towers", "elizabeth/limgrave" }
  local claire_week = { year = 2026, month = 12, day = 17 }
  local next_week = { year = 2026, month = 12, day = 21 }

  it("hands Shadowheart and Triss alternate weeks", function()
    local this_turn = assert(actions.rotation_of_the_week(claire_week, rotation))
    local next_turn = assert(actions.rotation_of_the_week(next_week, rotation))
    assert.equal("elizabeth", this_turn.franchise)
    assert.are_not.equal(this_turn.region, next_turn.region)
  end)

  it("comes back to the same character two weeks later", function()
    local two_weeks = { year = 2026, month = 12, day = 28 }
    assert.same(
      actions.rotation_of_the_week(claire_week, rotation),
      actions.rotation_of_the_week(two_weeks, rotation)
    )
  end)

  it("hands nothing without a rotation or with a malformed turn", function()
    assert.is_nil(actions.rotation_of_the_week(claire_week, nil))
    assert.is_nil(actions.rotation_of_the_week(claire_week, {}))
    assert.is_nil(actions.rotation_of_the_week(claire_week, { "malenia" }))
  end)
end)
