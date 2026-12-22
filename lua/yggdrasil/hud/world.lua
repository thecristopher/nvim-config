-- What the HUD reads from the world it stands in: the view the skin names, the palette and the
-- franchise's HUD words. Shared by every piece of the HUD.
local M = {}

-- every view in yggdrasil/hud/views a skin can name, anything else falls back to the roundtable
local VIEWS = { roundtable = true, inventory = true }

--- The skin's dashboard style: roundtable or inventory.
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

local dark = false

--- Puts the HUD under the World Tree's night, or back on the page.
---@param on boolean
---@return boolean changed
function M.nightfall(on)
  local changed = dark ~= on
  dark = on
  return changed
end

--- The region's palette and the blend helper every HUD look is mixed with. Under the tree's night the
--- night is the base.
---@return table palette, fun(a: string, b: string, t: number): string blend
function M.palette_and_blend()
  local p = require("yggdrasil.themes").palette()
  if dark then
    p = vim.tbl_extend("force", p, { base = require("yggdrasil.opening.tree").night() })
  end
  return p, require("yggdrasil.themes.actions").blend
end

--- The world's HUD words: what each view calls its stats, tabs and kinds.
---@return table
function M.lore()
  return require("yggdrasil.franchise").current().hud or {}
end

return M
