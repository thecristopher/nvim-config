-- Every quiet text measured on the surface it is really read on, from the highlight groups the editor
-- wears, in every open region at every phase of the day.
local themes = require("yggdrasil.themes.actions")
local art = require("yggdrasil.chrome.art")
local looks = require("yggdrasil.hud.actions.looks")
local skins = require("yggdrasil.skin.actions")

local lore = require("yggdrasil.franchise").current()
local colorscheme = require("plugins.colorscheme")[1].opts.custom_highlights

-- the groups of a region in a phase, as the editor paints them
local function groups_of(region, phase)
  local lit = themes.daylight(region, themes.phase_named(phase) --[[@as table]])
  local p = lit.palette
  local groups = vim.tbl_extend("force", colorscheme(p), art.groups(lit))
  local tabs = themes.bufferline_highlights(p)
  local tints = themes.derive(p)
  local skin = skins.for_region(lore.skin, region.skin)
  return {
    p = p,
    tints = tints,
    groups = groups,
    tabs = tabs,
    hud = looks.hud_groups(p, themes.blend, false),
    syntax = themes.syntax(p, skin.syntax),
  }
end

-- { what is read, its color, the surface under it }
local function quiet_texts(look)
  local p, t, g = look.p, look.tints, look.groups
  local comment, line = look.syntax.comment.fg, g.CursorLine.bg
  return {
    { "git blame on the cursor line", t.blame, line },
    { "an inlay hint on its own fill", g.LspInlayHint.fg, g.LspInlayHint.bg },
    { "a picker's folder", g.SnacksPickerDir.fg, g.NormalFloat.bg },
    {
      "a picker's folder on the chosen row",
      g.SnacksPickerDir.fg,
      g.SnacksPickerListCursorLine.bg,
    },
    { "breadcrumbs out of focus", g.WinBarNC.fg, g.WinBarNC.bg },
    { "the dashboard's footer", g.SnacksDashboardFooter.fg, p.base },
    { "a notice's footer", g.SnacksNotifierFooterInfo.fg, g.NormalFloat.bg },
    { "the HUD's keys", look.hud.YggHudDim.fg, look.hud.YggHudPanel.bg },
    { "a resting tab", look.tabs.background.fg, look.tabs.background.bg },
    { "a closed fold", g.Folded.fg, g.Folded.bg },
    { "a fold's tally", g.UfoFoldedEllipsis.fg, g.UfoFoldedEllipsis.bg },
    { "a delimiter", g.Delimiter.fg, p.base },
    { "a delimiter on the cursor line", g.Delimiter.fg, line },
    { "a code lens", g.LspCodeLens.fg, p.base },
    { "a comment in a selection", comment, g.Visual.bg },
    { "a comment on an added line", comment, g.DiffAdd.bg },
    { "a comment on a changed word", comment, g.DiffText.bg },
    { "a keyword in a selection", look.syntax.keyword.fg, g.Visual.bg },
    { "a type in a selection", look.syntax.type.fg, g.Visual.bg },
    { "a constant in a selection", look.syntax.constant.fg, g.Visual.bg },
  }
end

describe("quiet texts", function()
  for _, region in ipairs(themes.regions()) do
    for _, phase in ipairs(themes.phase_names()) do
      local where = ("%s at %s"):format(region.title, phase)

      it("read on their own surface in " .. where, function()
        for _, text in ipairs(quiet_texts(groups_of(region, phase))) do
          local ratio = themes.contrast(text[2], text[3])
          assert.is_true(ratio >= themes.READING, ("%s: %.2f"):format(text[1], ratio))
        end
      end)

      it("still look dimmer level by level in " .. where, function()
        local look = groups_of(region, phase)
        local p = look.p
        local levels = { p.overlay0, p.overlay1, p.overlay2, p.subtext0, p.subtext1, p.text }
        for index = 2, #levels do
          local step = themes.contrast(levels[index], p.base)
            / themes.contrast(levels[index - 1], p.base)
          assert.is_true(step >= 1.05, ("level %d is only %.2f brighter"):format(index, step))
        end
        assert.is_true(
          themes.contrast(look.syntax.comment.fg, p.base)
            > themes.contrast(look.groups.Delimiter.fg, p.base)
        )
      end)

      it("keep a selection and a changed word visible in " .. where, function()
        local look = groups_of(region, phase)
        for _, group in ipairs({ "Visual", "DiffText" }) do
          assert.is_true(themes.contrast(look.groups[group].bg, look.p.base) >= 1.3, group)
        end
      end)
    end
  end
end)
