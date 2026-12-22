local actions = require("yggdrasil.themes.actions")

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

local malenia = actions.find("haligtree").palette

local function brightness(hex)
  local r, g, b = hex:match("#(%x%x)(%x%x)(%x%x)")
  return tonumber(r, 16) + tonumber(g, 16) + tonumber(b, 16)
end

describe("regions", function()
  it("lists the open worlds in picker order", function()
    assert.same({ "shadowfell", "limbo", "limgrave" }, actions.names())
  end)

  it("still finds Malenia's sealed Haligtree for whoever pins it", function()
    assert.equal("Malenia", actions.find("haligtree").character)
  end)

  it("fills every catppuccin slot with a hex color in every region", function()
    for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
      for _, slot in ipairs(SLOTS) do
        assert.is_truthy(
          (region.palette[slot] or ""):match("^#%x%x%x%x%x%x$"),
          region.name .. "." .. slot
        )
      end
    end
  end)

  it("keeps errors and the accent apart in every region", function()
    for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
      assert.are_not.equal(region.palette.yellow, region.palette.red, region.name)
    end
  end)
end)

describe("resolve", function()
  it("finds Aelith's stage by name", function()
    assert.equal("Limgrave", actions.resolve("limgrave").title)
  end)

  it("falls back to the Shadowfell for an unknown region", function()
    assert.equal("shadowfell", actions.resolve("godrick_was_never_here").name)
  end)

  it("falls back to the Shadowfell when nothing was saved", function()
    assert.equal("shadowfell", actions.resolve(nil).name)
  end)
end)

describe("next_name", function()
  it("moves from the Shadowfell to Limbo", function()
    assert.equal("limbo", actions.next_name("shadowfell"))
  end)

  it("wraps from Limgrave back to the Shadowfell", function()
    assert.equal("shadowfell", actions.next_name("limgrave"))
  end)
end)

describe("blend", function()
  it("returns the background at zero", function()
    assert.equal("#0D0B09", actions.blend("#C9A84C", "#0D0B09", 0))
  end)

  it("returns the foreground at one", function()
    assert.equal("#C9A84C", actions.blend("#C9A84C", "#0D0B09", 1))
  end)

  it("meets in the middle at one half", function()
    assert.equal("#808080", actions.blend("#FFFFFF", "#000000", 0.5))
  end)
end)

describe("derive", function()
  it("tints the insert cursorline more than the normal one", function()
    local tints = actions.derive(malenia)
    assert.is_true(brightness(tints.cursorline_insert) > brightness(tints.cursorline))
  end)

  it("tints the Haligtree's cursorline a faint rot", function()
    local p = actions.find("haligtree").palette
    assert.equal(actions.blend(p.yellow, p.base, 0.06), actions.derive(p).cursorline)
  end)

  it("lifts the side panel floor above Malenia's base", function()
    assert.is_true(brightness(actions.derive(malenia).panel) > brightness(malenia.base))
  end)

  it("keeps the panel darker than surface0 so it stays a background", function()
    assert.is_true(brightness(actions.derive(malenia).panel) < brightness(malenia.surface0))
  end)

  it("tints the separator with the region accent", function()
    local p = actions.find("haligtree").palette
    assert.is_true(actions.hue_distance(actions.derive(p).separator, p.yellow) < 25)
  end)

  for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
    it(
      ("draws a separator in %s that reads as clearly as everywhere else"):format(region.title),
      function()
        local separator = actions.derive(region.palette).separator
        assert.is_true(actions.contrast(separator, region.palette.base) >= 2.0)
      end
    )

    it(("lifts %s's panels enough to see but not enough to glare"):format(region.title), function()
      local ratio = actions.contrast(actions.derive(region.palette).panel, region.palette.base)
      assert.is_true(ratio >= 1.07 and ratio < 1.15)
    end)
  end
end)

describe("slot_contrast", function()
  local claire = { base = "#000000", red = "#FF0000", overlay0 = "#777777" }

  it("measures a gray on the base", function()
    assert.equal(actions.contrast("#777777", "#000000"), actions.slot_contrast(claire, "overlay0"))
  end)

  it("measures red on its own error background, which reads lower than on the base", function()
    local on_tint = actions.slot_contrast(claire, "red")
    assert.equal(actions.contrast("#FF0000", actions.blend("#FF0000", "#000000", 0.10)), on_tint)
    assert.is_true(on_tint < actions.contrast("#FF0000", "#000000"))
  end)
end)

describe("contrast", function()
  it("is 21 for black on white", function()
    assert.equal(21, actions.contrast("#000000", "#FFFFFF"))
  end)

  it("is 1 for the same color", function()
    assert.equal(1, actions.contrast("#C9A84C", "#C9A84C"))
  end)
end)

describe("tint_to_contrast", function()
  it("mixes just enough of the accent to hit the target", function()
    local mixed = actions.tint_to_contrast("#C9A84C", "#0D0B09", 2.0)
    assert.is_true(actions.contrast(mixed, "#0D0B09") >= 2.0)
  end)

  it("stops before reaching the full accent when it does not need it", function()
    assert.are_not.equal("#C9A84C", actions.tint_to_contrast("#C9A84C", "#0D0B09", 2.0))
  end)

  it("gives back the accent itself when no mix is bright enough", function()
    assert.equal("#111111", actions.tint_to_contrast("#111111", "#101010", 5))
  end)
end)

describe("muted", function()
  it("calls Malenia's gray text shade muted", function()
    assert.is_true(actions.muted("#BEB69E"))
  end)

  it("lets Claire's amber stand on its own color", function()
    assert.is_false(actions.muted("#E8B06A"))
  end)
end)

describe("syntax function weight", function()
  it("gives a gray function with no style the bold it needs", function()
    local painted = actions.syntax(malenia, { ["function"] = { color = "subtext1" } })
    assert.same({ "bold" }, painted["function"].style)
  end)

  it("keeps the style Malenia's signature already gave a gray function", function()
    local painted =
      actions.syntax(malenia, { ["function"] = { color = "subtext1", style = { "italic" } } })
    assert.same({ "italic" }, painted["function"].style)
  end)

  it("leaves a function colored enough to stand apart without weight", function()
    local painted = actions.syntax(malenia, { ["function"] = { color = "green" } })
    assert.is_false(actions.muted(painted["function"].fg))
    assert.same({}, painted["function"].style)
  end)
end)

describe("ui builders", function()
  it("paints lualine normal mode with the region accent", function()
    assert.equal(malenia.yellow, actions.lualine_theme(malenia).normal.a.bg)
  end)

  it("paints lualine insert mode in grace green", function()
    assert.equal(malenia.green, actions.lualine_theme(malenia).insert.a.bg)
  end)

  it("marks the selected bufferline tab with the accent", function()
    assert.equal(malenia.yellow, actions.bufferline_highlights(malenia).indicator_selected.fg)
  end)

  it("leads the indent rainbow with the accent", function()
    assert.equal(malenia.yellow, actions.rainbow(malenia)[1])
  end)

  it("gives indent guides one color per rainbow level", function()
    assert.equal(#actions.rainbow(malenia), #actions.indent_guides(malenia))
  end)

  for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
    it(
      ("keeps %s's scope louder than the outermost guide it shares a color with"):format(
        region.title
      ),
      function()
        local p = region.palette
        local guide = actions.indent_guides(p)[1]
        assert.is_true(actions.contrast(p.yellow, p.base) > actions.contrast(guide, p.base))
      end
    )
  end
end)

describe("mode_look", function()
  local tints = actions.derive(malenia)

  it("warms the cursor line in insert mode", function()
    assert.equal(tints.cursorline_insert, actions.mode_look(malenia, tints, "i").cursorline)
  end)

  it("paints the line number lavender in visual block mode", function()
    assert.equal(malenia.lavender, actions.mode_look(malenia, tints, "\22").number)
  end)

  it("falls back to the region accent in normal mode", function()
    assert.equal(malenia.yellow, actions.mode_look(malenia, tints, "n").number)
  end)
end)

describe("characters", function()
  it("gives every region a champion and names its portrait file", function()
    for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
      assert.is_truthy(region.character, region.name)
      assert.is_truthy(region.portrait:match("%.jpg$"), region.portrait)
    end
  end)

  it("keeps every region's portrait on disk", function()
    local root = vim.fn.getcwd() .. "/images/portraits/"
    for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
      assert.equal(1, vim.fn.filereadable(root .. region.portrait), region.portrait)
    end
  end)

  it("keeps every other look of a region on disk", function()
    local root = vim.fn.getcwd() .. "/images/portraits/"
    for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
      for _, look in ipairs(region.looks or {}) do
        assert.equal(1, vim.fn.filereadable(root .. look.portrait), look.portrait)
        assert.equal(1, vim.fn.filereadable(root .. look.figure), look.figure)
      end
    end
  end)

  it("never lets two regions share an accent", function()
    local seen = {}
    for _, region in ipairs(require("yggdrasil.franchise.lore.elizabeth").regions) do
      assert.is_nil(seen[region.palette.yellow], region.name)
      seen[region.palette.yellow] = true
    end
  end)

  it("crowns Malenia in the Haligtree", function()
    assert.equal("Malenia", actions.find("haligtree").character)
  end)
end)

describe("cursor_group", function()
  it("gives Claire's insert mode the grace green cursor", function()
    assert.equal("YggCursorInsert", actions.cursor_group("i"))
  end)

  it("paints every visual flavor with the same cursor, blockwise included", function()
    assert.equal("YggCursorVisual", actions.cursor_group("v"))
    assert.equal("YggCursorVisual", actions.cursor_group("V"))
    assert.equal("YggCursorVisual", actions.cursor_group("\22"))
  end)

  it("keeps the plain Cursor for normal and operator pending modes", function()
    assert.equal("Cursor", actions.cursor_group("n"))
    assert.equal("Cursor", actions.cursor_group("no"))
  end)

  it("falls back to the plain Cursor before any mode is known", function()
    assert.equal("Cursor", actions.cursor_group(nil))
  end)
end)

describe("guicursor", function()
  it("hands every mode group to the terminal cursor", function()
    local value = actions.guicursor()
    for _, group in pairs(actions.CURSOR_GROUPS) do
      assert.is_truthy(value:find(group, 1, true), group)
    end
  end)

  it("keeps the insert cursor a thin bar so Malenia's love letters stay readable", function()
    assert.is_truthy(actions.guicursor():find("i-ci-ve:ver25-YggCursorInsert", 1, true))
  end)

  it("underlines Jill's typing when the skin asks for a typewriter caret", function()
    local value = actions.guicursor({ insert = "hor15" })
    assert.is_truthy(value:find("i-ci-ve:hor15-YggCursorInsert", 1, true))
    assert.is_truthy(value:find("n-sm:block-Cursor", 1, true))
  end)

  it("lets Inde's cursor blink like a campfire", function()
    local value = actions.guicursor({ normal = "block-blinkon600-blinkoff300" })
    assert.is_truthy(value:find("n-sm:block-blinkon600-blinkoff300-Cursor", 1, true))
  end)
end)

describe("of_the_week", function()
  local names = { "haligtree", "limgrave", "raccoon_city" }

  it("keeps Malenia in the same region all week", function()
    assert.equal(
      actions.of_the_week("2026-10-26", "elizabeth", names),
      actions.of_the_week("2026-10-26", "elizabeth", names)
    )
  end)

  it("always lands on a real region", function()
    assert.is_true(vim.tbl_contains(names, actions.of_the_week("2026-02-09", "elizabeth", names)))
  end)

  it("moves through more than one region over Claire and Inde's autumn", function()
    local seen = {}
    for _, monday in ipairs({ "2026-09-07", "2026-09-14", "2026-09-21", "2026-09-28", "2026-10-05" }) do
      seen[actions.of_the_week(monday, "elizabeth", names)] = true
    end
    assert.is_true(vim.tbl_count(seen) > 1)
  end)
end)

describe("choice_for", function()
  it("keeps the region Claire picked this week", function()
    assert.equal("limgrave", actions.choice_for("2026-10-26 limgrave", "2026-10-26"))
  end)

  it("lets go of a pick whose world was sealed since", function()
    assert.is_nil(actions.choice_for("2026-10-26 haligtree", "2026-10-26"))
  end)

  it("lets last week's pick go on Monday", function()
    assert.is_nil(actions.choice_for("2026-10-19 limgrave", "2026-10-26"))
  end)

  it("ignores a region Wesker made up", function()
    assert.is_nil(actions.choice_for("2026-10-26 umbrella_hq", "2026-10-26"))
  end)

  it("ignores the old file that held only a name", function()
    assert.is_nil(actions.choice_for("limgrave", "2026-10-26"))
  end)
end)

describe("encode_choice", function()
  it("writes Inde's pick with its day", function()
    assert.equal("2026-10-26 haligtree", actions.encode_choice("2026-10-26", "haligtree"))
  end)
end)

describe("phase", function()
  it("lights Claire's morning coffee at dawn", function()
    assert.equal("dawn", actions.phase(6).phase)
  end)

  it("brightens Claire's morning walk the most", function()
    assert.equal("morning", actions.phase(9).phase)
  end)

  it("turns to noon for Inde's lunch date", function()
    assert.equal("noon", actions.phase(12).phase)
  end)
end)

describe("phase_named", function()
  it("finds the night of Malenia's stargazing date", function()
    assert.equal("night", actions.phase_named("night").phase)
  end)

  it("knows no phase called auto", function()
    assert.is_nil(actions.phase_named("auto"))
  end)
end)

describe("phase_names", function()
  it("lists every phase once for Claire to hold", function()
    assert.same(
      { "night", "dawn", "morning", "noon", "afternoon", "golden" },
      actions.phase_names()
    )
  end)
end)

describe("phase_choice_for", function()
  it("reads back the night Inde held today", function()
    assert.equal("night", actions.phase_choice_for("2026-12-07 night", "2026-12-07"))
  end)

  it("lets yesterday's golden hour go at midnight", function()
    assert.is_nil(actions.phase_choice_for("2026-12-06 golden", "2026-12-07"))
  end)

  it("lets the hour decide when auto was picked", function()
    assert.is_nil(actions.phase_choice_for("2026-12-07 auto", "2026-12-07"))
  end)

  it("ignores a phase nobody has, like Wesker's eclipse", function()
    assert.is_nil(actions.phase_choice_for("2026-12-07 eclipse", "2026-12-07"))
  end)
end)

describe("daylight", function()
  local oklch = require("yggdrasil.themes.actions.oklch")
  local region = {
    name = "haligtree",
    palette = {
      base = "#000000",
      mantle = "#000000",
      crust = "#000000",
      yellow = "#E5C07B",
      peach = "#FF8000",
      red = "#C02030",
      text = "#FFFFFF",
      blue = "#0000FF",
      rosewater = "#FFC0C0",
    },
  }
  local function lightness(hex)
    return (oklch.to_lch(hex))
  end
  local function lch_hue(hex)
    local _, _, hue = oklch.to_lch(hex)
    return hue
  end

  it("lifts Malenia's morning page more than her afternoon", function()
    local morning = actions.daylight(region, actions.phase(9)).palette.base
    local afternoon = actions.daylight(region, actions.phase(16)).palette.base
    assert.is_true(lightness(morning) > lightness(afternoon))
  end)

  it("sinks the night deepest of all", function()
    local night = actions.daylight(region, actions.phase(23)).palette.base
    local golden = actions.daylight(region, actions.phase(18)).palette.base
    assert.is_true(lightness(night) < lightness(golden))
  end)

  it("tints Malenia's page with her main color", function()
    local base = actions.daylight(region, actions.phase(12)).palette.base
    assert.is_true(math.abs(lch_hue(base) - lch_hue("#E5C07B")) < 8)
  end)

  it("keeps Claire's red red, readable on every page", function()
    for _, hour in ipairs({ 7, 9, 13, 16, 18, 23 }) do
      local lit = actions.daylight(region, actions.phase(hour)).palette
      assert.is_true(math.abs(lch_hue(lit.red) - lch_hue("#C02030")) < 4)
      assert.is_true(actions.contrast(lit.red, lit.base) >= actions.ACCENT_CONTRAST)
    end
  end)

  it("lets Inde read the text clearly on the lightest page", function()
    local lit = actions.daylight(region, actions.phase(9)).palette
    assert.is_true(actions.contrast(lit.text, lit.base) >= 10)
  end)

  it("pulls the accents a step down at night", function()
    local noon = actions.daylight(region, actions.phase(12)).palette
    local night = actions.daylight(region, actions.phase(23)).palette
    assert.is_true(lightness(night.peach) <= lightness(noon.peach))
  end)

  it("names the lit copy after its phase", function()
    assert.equal("golden", actions.daylight(region, actions.phase(18)).phase)
  end)

  it("leaves the region it lit as it was", function()
    actions.daylight(region, actions.phase(23))
    assert.equal("#000000", region.palette.base)
  end)

  it("tints Malenia's night with her own color", function()
    local own = vim.tbl_extend("force", region, { night = { color = "blue" } })
    local base = actions.daylight(own, actions.phase(23)).palette.base
    assert.is_true(math.abs(lch_hue(base) - lch_hue("#0000FF")) < 8)
  end)

  it("wears the night colors the region writes for itself", function()
    local own = vim.tbl_extend("force", region, { night = { palette = { rosewater = "#C0C0FF" } } })
    assert.equal("#C0C0FF", actions.daylight(own, actions.phase(23)).palette.rosewater)
  end)

  it("calms the page and the accents of a world that would tire Inde, never its errors", function()
    local calm = vim.tbl_extend("force", region, {
      calm = { page = 0.01, main = 0.1, accents = 0.09 },
    })
    local loud = actions.daylight(region, actions.phase(13)).palette
    local soft = actions.daylight(calm, actions.phase(13)).palette
    local function chroma(color)
      return (select(2, oklch.to_lch(color)))
    end
    assert.is_true(chroma(soft.base) < 0.013)
    assert.is_true(chroma(soft.yellow) < 0.105)
    assert.is_true(chroma(soft.peach) < 0.095)
    assert.is_true(math.abs(chroma(soft.red) - chroma(loud.red)) < 0.01)
  end)

  it("keeps the page of every open world quiet enough to code on, at any hour", function()
    for _, name in ipairs(actions.names()) do
      for _, phase in ipairs(actions.DAYLIGHT) do
        local p = actions.daylight(assert(actions.find(name)), phase).palette
        local _, chroma = oklch.to_lch(p.base)
        assert.is_true(chroma < 0.035, name .. " " .. phase.phase)
        assert.is_true(actions.contrast(p.text, p.base) >= 10, name .. " " .. phase.phase)
      end
    end
  end)

  it("keeps the night out of Claire's day", function()
    local own = vim.tbl_extend("force", region, { night = { color = "blue" } })
    assert.same(
      actions.daylight(region, actions.phase(12)).palette,
      actions.daylight(own, actions.phase(12)).palette
    )
  end)
end)

describe("in_tone_of", function()
  local oklch = require("yggdrasil.themes.actions.oklch")

  it("wears Aelith's warm page on a gray fill and keeps its lightness", function()
    local fill = actions.in_tone_of("#3A3A3A", "#2D2015")
    local fill_lightness, _, fill_hue = oklch.to_lch(fill)
    local gray_lightness = oklch.to_lch("#3A3A3A")
    local _, _, page_hue = oklch.to_lch("#2D2015")
    assert.is_true(math.abs(fill_hue - page_hue) < 5)
    assert.is_true(math.abs(fill_lightness - gray_lightness) < 0.01)
  end)
end)

describe("lift_to_floors", function()
  it("lifts Leon's faint line numbers until they read", function()
    local p = { base = "#0D0A08", text = "#E2DCC8", overlay0 = "#2A2420" }
    actions.lift_to_floors(p)
    assert.is_true(actions.contrast(p.overlay0, p.base) >= actions.SLOT_FLOORS.overlay0)
  end)

  it("leaves a slot that already reads as it was", function()
    local p = { base = "#0D0A08", text = "#E2DCC8", overlay0 = "#6E5954" }
    actions.lift_to_floors(p)
    assert.equal("#6E5954", p.overlay0)
  end)
end)

describe("daylight_key", function()
  it("keeps Elizabeth's Malenia apart from the Haligtree's own", function()
    assert.are_not.equal(
      actions.daylight_key("elden_ring", "haligtree", "night"),
      actions.daylight_key("elizabeth", "haligtree", "night")
    )
  end)
end)

describe("bufferline_highlights", function()
  local palette = require("yggdrasil.franchise.lore.elizabeth.regions")[1].palette
  local groups = actions.bufferline_highlights(palette)

  it("gives every piece of Claire's open tab one background and one underline", function()
    for name, attrs in pairs(groups) do
      if name:find("_selected$") and not name:find("^tab") then
        assert.equal(groups.buffer_selected.bg, attrs.bg, name)
        assert.equal(palette.yellow, attrs.sp, name)
      end
    end
  end)

  it("keeps the tab Inde left for the tree without seams", function()
    for name, attrs in pairs(groups) do
      if name:find("_visible$") then
        assert.equal(groups.buffer_visible.bg, attrs.bg, name)
      end
    end
  end)

  it("leaves the severity to the glyph, never to the name of Malenia's file", function()
    assert.equal(groups.buffer_selected.fg, groups.warning_selected.fg)
    assert.equal(palette.peach, groups.warning_diagnostic_selected.fg)
    assert.equal(palette.red, groups.error_diagnostic.fg)
  end)
end)
