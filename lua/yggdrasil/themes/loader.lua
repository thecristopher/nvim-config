-- Loads the plugin's recolored Mocha even when the runtime includes a Catppuccin theme.
local M = {}

--- Compiles the region's theme and loads the plugin's unambiguous colorscheme name.
---@param opts table Catppuccin options with the current region's color overrides
function M.load(opts)
  package.loaded["catppuccin.lib.compiler"] = nil
  require("catppuccin").setup(opts)
  vim.cmd.colorscheme("catppuccin-mocha")
end

return M
