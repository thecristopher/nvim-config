-- The HUD's highlight looks: its groups at rest, the selection flash, the sunk look it rises from
-- and the cascade that unveils it row by row. Pure logic only.
local M = {}

--- The HUD's highlight groups at rest, from the region's palette.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param plates boolean whether the tabs are plates (Resident Evil) or a rule (Elden Ring)
---@return table<string, table> groups for nvim_set_hl
function M.hud_groups(p, blend, plates)
  local surface = require("yggdrasil.hud.actions.surface")
  local themes = require("yggdrasil.themes.actions")
  -- the key hints, dates and flavor lines sit on the panels as much as on the page
  local quiet = themes.lift(p.overlay1, p.text, surface.tones(p, blend).panel, themes.READING)
  local groups = {
    YggHudCrestBase = { fg = blend(p.yellow, p.base, 0.65) },
    YggHudActive = { fg = p.base, bg = p.yellow, bold = true },
    YggHudTitle = { fg = p.yellow, bold = true },
    YggHudTab = plates and { fg = p.subtext0, bg = surface.tones(p, blend).card }
      or { fg = p.overlay1 },
    YggHudTabSel = plates and { fg = p.base, bg = p.yellow, bold = true }
      or { fg = p.yellow, bold = true },
    YggHudRule = { fg = p.surface2 },
    YggHudRuleSel = { fg = p.yellow },
    YggHudSection = { fg = p.subtext0, italic = true },
    YggHudName = { fg = p.text, bold = true },
    YggHudDim = { fg = quiet },
    YggHudFrame = { fg = p.overlay0 },
    YggHudFrameSel = { fg = p.yellow, bold = true },
    YggHudSlotSel = { bg = blend(p.yellow, p.base, 0.16) },
    YggHudIcon = { fg = p.text },
    YggHudKey = { fg = p.rosewater, bold = true },
    YggHudCount = { fg = p.subtext1 },
    YggHudDesc = { fg = p.subtext0 },
    YggHudHint = { fg = quiet },
    YggHudBanner = { fg = p.yellow, bold = true },
    -- the Roundtable: the light that runs along the selected frame, the item's category and its lore
    YggHudGlint = { fg = blend(p.yellow, "#FFFFFF", 0.55), bold = true },
    YggHudCategory = { fg = p.peach, italic = true },
    YggHudFlavor = { fg = quiet, italic = true },
    -- the attaché case: its empty cells, the green ammo digits and the survivor's condition
    YggHudCase = { fg = p.surface1 },
    YggHudAmmo = { fg = p.green, bold = true },
    YggHudReview = { fg = p.blue, bold = true },
    YggHudPull = { fg = p.peach, bold = true },
    YggHudMention = { fg = p.pink, bold = true },
    YggHudTodo = { fg = p.sky, bold = true },
    YggHudWork = { fg = p.green, bold = true },
    YggHudDecision = { fg = p.mauve, bold = true },
    YggHudFilterSel = { fg = p.base, bg = p.yellow, bold = true },
    YggHudFine = { fg = p.green, bold = true },
    YggHudCaution = { fg = p.peach, bold = true },
    YggHudDanger = { fg = p.red, bold = true },
  }
  for distance = 0, 4 do
    groups["YggHudMarquee" .. distance] =
      { fg = blend(p.rosewater, p.yellow, distance / 5), bold = true }
  end
  local ambient = require("yggdrasil.hud.actions.ambient")
  return vim.tbl_extend("force", groups, surface.groups(p, blend), ambient.groups(p, blend))
end

--- The selection lit up for the moment it lands: a stronger glow and a frame that turns to light,
--- faded back to rest right after so the eye follows the jump.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@return table<string, table>
function M.selection_flash(p, blend)
  local lit = blend(p.yellow, p.base, 0.38)
  return {
    YggHudSlotSel = { bg = lit },
    YggHudSlotEdge = { fg = lit },
    YggHudFrameSel = { fg = blend(p.text, p.yellow, 0.6), bold = true },
  }
end

--- The groups sunk toward the background, where the HUD's entrance starts from.
---@param groups table<string, table>
---@param base string the background color
---@param blend fun(fg: string, bg: string, alpha: number): string
---@param amount number how much of each color is left, 0 is the background itself
---@return table<string, table>
function M.sunk(groups, base, blend, amount)
  local out = {}
  for name, look in pairs(groups) do
    local copy = vim.deepcopy(look)
    for _, key in ipairs({ "fg", "bg" }) do
      if type(copy[key]) == "string" then
        copy[key] = blend(copy[key], base, amount)
      end
    end
    out[name] = copy
  end
  return out
end

-- how long the HUD takes to unveil itself from its first row to its last
M.CASCADE_MS = 420

--- The HUD halfway through its entrance: the rows above the front drawn, the ones under it still
--- blank, so the stage unveils itself from the top down.
---@param lines string[]
---@param marks table[] as compose returns them, zero based rows
---@param shown integer how many rows are drawn so far
---@return string[] lines, table[] marks
function M.cascade(lines, marks, shown)
  local out = {}
  for index, line in ipairs(lines) do
    out[index] = index <= shown and line or ""
  end
  local kept = vim.tbl_filter(function(mark)
    return mark[1] < shown
  end, marks)
  return out, kept
end

return M
