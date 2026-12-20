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
  local groups = {
    YggHudCrest = { fg = blend(p.yellow, p.text, 0.52), bold = true },
    YggHudCrestBase = { fg = blend(p.yellow, p.base, 0.65) },
    YggHudActive = { fg = p.base, bg = p.yellow, bold = true },
    YggHudChip = { fg = p.rosewater, bg = blend(p.rosewater, p.base, 0.17), bold = true },
    YggHudTitle = { fg = p.yellow, bold = true },
    YggHudTab = plates and { fg = p.subtext0, bg = surface.tones(p, blend).card }
      or { fg = p.overlay1 },
    YggHudTabSel = plates and { fg = p.base, bg = p.yellow, bold = true }
      or { fg = p.yellow, bold = true },
    YggHudRule = { fg = p.surface2 },
    YggHudRuleSel = { fg = p.yellow },
    YggHudSection = { fg = p.subtext0, italic = true },
    YggHudName = { fg = p.text, bold = true },
    YggHudDim = { fg = p.overlay0 },
    YggHudFrame = { fg = p.overlay0 },
    YggHudFrameSel = { fg = p.yellow, bold = true },
    YggHudSlotSel = { bg = blend(p.yellow, p.base, 0.16) },
    YggHudIcon = { fg = p.text },
    YggHudKey = { fg = p.rosewater, bold = true },
    YggHudCount = { fg = p.subtext1 },
    YggHudDesc = { fg = p.subtext0 },
    YggHudHint = { fg = p.overlay1 },
    YggHudBanner = { fg = p.yellow, bold = true },
    -- the dressing room: hearts resting soft and dim, lit as the hub chases light around them,
    -- and the dressing table under the mirror
    YggHudHeart = { fg = blend(p.pink, p.base, 0.45) },
    YggHudHeartLit = { fg = blend(p.pink, "#FFFFFF", 0.75), bold = true },
    YggHudDesk = { fg = p.surface1 },
    -- the dressing room's spotlight spills softly onto the pieces beside the selected one
    YggHudSpotNear = { bg = blend(p.yellow, p.base, 0.06) },
    -- the Roundtable: the light that runs along the selected frame, the item's category and its lore
    YggHudGlint = { fg = blend(p.yellow, "#FFFFFF", 0.55), bold = true },
    YggHudCategory = { fg = p.peach, italic = true },
    YggHudFlavor = { fg = p.overlay1, italic = true },
    -- the attaché case: its empty cells, the green ammo digits and the survivor's condition
    YggHudCase = { fg = p.surface1 },
    YggHudAmmo = { fg = p.green, bold = true },
    YggHudFine = { fg = p.green, bold = true },
    YggHudCaution = { fg = p.peach, bold = true },
    YggHudDanger = { fg = p.red, bold = true },
  }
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
