local actions = require("yggdrasil.skin.actions")

describe("toggleterm_border", function()
  it("calls rounded curved, the way toggleterm does", function()
    assert.equal("curved", actions.toggleterm_border("rounded"))
  end)

  it("passes double through untouched", function()
    assert.equal("double", actions.toggleterm_border("double"))
  end)
end)

describe("ornate", function()
  it("frames Malenia's title in gold ornaments", function()
    assert.equal("◈ Malenia ◈", actions.ornate("Malenia", { ornament = { "◈ ", " ◈" } }))
  end)

  it("leaves the title bare when the skin has no ornament", function()
    assert.equal("Claire", actions.ornate("Claire", {}))
  end)
end)

describe("sign_text", function()
  it("keys every sign by its severity", function()
    local severity = vim.diagnostic.severity
    local text =
      actions.sign_text({ error = "󰂧", warn = "▲", hint = "◆", info = "◇" }, severity)
    assert.equal("󰂧", text[severity.ERROR])
    assert.equal("◇", text[severity.INFO])
  end)
end)

describe("level_icon", function()
  local icons = { error = "󰋔", info = "󰆥" }

  it("dresses Inde's error in the franchise's glyph", function()
    assert.equal("󰋔", actions.level_icon(icons, "error", nil))
  end)

  it("keeps the glyph Claire's notification already brought", function()
    assert.equal("󰗶", actions.level_icon(icons, "error", "󰗶"))
  end)

  it("treats a blank glyph as none, the way snacks leaves it", function()
    assert.equal("󰆥", actions.level_icon(icons, "info", ""))
  end)

  it("stays empty for a level the skin has no glyph for", function()
    assert.equal("", actions.level_icon(icons, "trace", nil))
    assert.equal("", actions.level_icon(nil, "warn", nil))
  end)
end)

describe("glyph options", function()
  local glyphs = {
    list = { tab = "▸ ", trail = "░", nbsp = "␣" },
    fold = { open = "󰋑", close = "󰋕" },
    diff = "╱",
    keys = { breadcrumb = "▶", separator = "▸" },
  }

  it("marks Jill's trailing spaces with static", function()
    assert.same({ tab = "▸ ", trail = "░", nbsp = "␣" }, actions.listchars(glyphs))
  end)

  it("folds Inde's love letters under hearts and keeps the filler blank", function()
    local fill = actions.fillchars(glyphs)
    assert.equal("󰋑", fill.foldopen)
    assert.equal("󰋕", fill.foldclose)
    assert.equal(" ", fill.eob)
  end)

  it("draws the lines between Claire's windows and past her letter's end in the skin", function()
    local fill = actions.fillchars(vim.tbl_extend("force", glyphs, {
      eob = "·",
      split = { vert = "║", horiz = "═" },
    }))
    assert.equal("·", fill.eob)
    assert.equal("║", fill.vert)
    assert.equal("═", fill.horiz)
  end)

  it("leaves the icon of each which-key group alone, with no mark before its name", function()
    assert.same(
      { breadcrumb = "▶", separator = "▸", group = "" },
      actions.which_key_icons(glyphs)
    )
  end)
end)

describe("forget_resolved_opts", function()
  it("lets Claire's bufferline read the new franchise's tabs on the next setup", function()
    local plugin = { _ = { cache = { opts = { separator_style = "thick" }, keys = { "x" } } } }
    actions.forget_resolved_opts(plugin)
    assert.is_nil(plugin._.cache.opts)
    assert.same({ "x" }, plugin._.cache.keys)
  end)

  it("leaves a plugin lazy never resolved alone", function()
    assert.has_no.errors(function()
      actions.forget_resolved_opts({ _ = {} })
      actions.forget_resolved_opts(nil)
    end)
  end)
end)

describe("for_region", function()
  local franchise = {
    border = "rounded",
    ornament = { "◈ ", " ◈" },
    glyphs = { prompt = "> ", spinner = { frames = { "a", "b", "c", "d" }, interval = 140 } },
    combat = { parry = "x", relic = "◆" },
  }

  it("dresses Malenia's region in her own frame", function()
    assert.equal("single", actions.for_region(franchise, { border = "single" }).border)
  end)

  it("keeps every piece the region leaves alone", function()
    local dressed = actions.for_region(franchise, { combat = { parry = "y" } })
    assert.equal("y", dressed.combat.parry)
    assert.equal("◆", dressed.combat.relic)
    assert.equal("rounded", dressed.border)
  end)

  it("replaces a list whole so Claire's three frames never mix with four", function()
    local dressed =
      actions.for_region(franchise, { glyphs = { spinner = { frames = { "1", "2", "3" } } } })
    assert.same({ "1", "2", "3" }, dressed.glyphs.spinner.frames)
    assert.equal(140, dressed.glyphs.spinner.interval)
  end)

  it("leaves the franchise's skin as its lore wrote it for Inde's next role", function()
    actions.for_region(franchise, { border = "double", glyphs = { prompt = "♥ " } })
    assert.equal("rounded", franchise.border)
    assert.equal("> ", franchise.glyphs.prompt)
  end)

  it("hands back a copy of the franchise's skin when the region changes nothing", function()
    local dressed = actions.for_region(franchise, nil)
    assert.same(franchise, dressed)
    assert.are_not.equal(franchise, dressed)
  end)
end)

describe("signed", function()
  local signature = { name = "Inde Navarrete", color = "#E0457B", monogram = "I", kiss = "x" }

  local function dressed()
    return {
      ornament = { "♛ ", " ♛" },
      tree = { left = "○", cleared = "♛" },
      signature = signature,
    }
  end

  it("lets Inde's monogram lead every title Malenia's role wears", function()
    assert.same({ "I ", " ♛" }, actions.signed(dressed()).ornament)
  end)

  it("marks every room Claire clears with Inde's kiss", function()
    local tree = actions.signed(dressed()).tree
    assert.equal("x", tree.cleared)
    assert.equal("○", tree.left)
  end)

  it("leaves a skin without a signature as Leon's region wrote it", function()
    local plain = { ornament = { "◈ ", " ◈" }, tree = { cleared = "◆" } }
    assert.same({ "◈ ", " ◈" }, actions.signed(plain).ornament)
    assert.equal("◆", plain.tree.cleared)
  end)
end)

describe("the marks of Claire's worlds", function()
  local lore = require("yggdrasil.franchise.lore.elizabeth")

  it("wears the same glyph for a warning in the gutter, the tabs, the tree and the bar", function()
    for level, glyph in pairs(lore.skin.signs) do
      assert.equal(lore.skin.icons[level], glyph, level)
    end
  end)

  it("never marks an unsaved letter with something that reads as close", function()
    for name, world in pairs(lore.universes) do
      assert.is_false(vim.tbl_contains({ "✕", "×", "󰅖" }, world.modified), name)
    end
  end)
end)
