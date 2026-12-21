local M = {}
local defaults = {
  home = "Home",
  projects = "Projects",
  quests = "Quests",
  memories = "Memories",
  symbol = "󰃭",
  victory = "Quest complete",
}
function M.resolve(lore, region)
  local universe = (lore.universes or {})[region.universe]
  return vim.tbl_extend("force", defaults, universe or {}, region.atlas or {})
end
function M.current()
  return M.resolve(require("yggdrasil.franchise").current(), require("yggdrasil.themes").current())
end
return M
