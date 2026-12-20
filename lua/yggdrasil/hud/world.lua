-- What the HUD reads from the world it stands in: the view the skin names, the palette and the
-- franchise's HUD words. Shared by every piece of the HUD.
local M = {}

-- every view in yggdrasil/hud/views a skin can name, anything else falls back to the roundtable
local VIEWS = { roundtable = true, inventory = true, wardrobe = true }

--- The skin's dashboard style: roundtable, inventory or wardrobe.
---@return string
function M.style()
  return require("yggdrasil.franchise").current().skin.dashboard
end

-- Explicit layout choices belong to the current franchise for this session.
local layouts = {}
function M.layout(name)
  local franchise = require("yggdrasil.franchise").name()
  if name then
    layouts[franchise] = name
  end
  if layouts[franchise] then
    return layouts[franchise]
  end
  if vim.g.yggdrasil_hud_classic ~= nil then
    return vim.g.yggdrasil_hud_classic and "classic" or "atlas"
  end
  return franchise == "elizabeth" and "atlas" or "classic"
end

--- The view module that draws the style in use.
---@return table
function M.view()
  local style = M.style()
  return require("yggdrasil.hud.views." .. (VIEWS[style] and style or "roundtable"))
end

--- The region's palette and the blend helper every HUD look is mixed with.
---@return table palette, fun(a: string, b: string, t: number): string blend
function M.palette_and_blend()
  return require("yggdrasil.themes").palette(), require("yggdrasil.themes.actions").blend
end

--- The world's HUD words: what each view calls its stats, tabs and kinds.
---@return table
function M.lore()
  return require("yggdrasil.franchise").current().hud or {}
end

return M
