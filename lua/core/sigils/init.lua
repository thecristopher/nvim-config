-- The sigils: the franchise's own marks (a grace, a herb, a heart...) drawn in the Eldentree Sigils
-- font, traded for the skin's Nerd Font glyphs once the terminal can draw them, which today means
-- Ghostty with the font installed (fonts/EldentreeSigils.otf, ./scripts/install.sh copies it).
-- Runs before core/skin so every component reads the sigils. vim.g.eldentree_sigils = false keeps
-- the Nerd Font glyphs.
local actions = require("core.sigils.actions")

local M = {}

local FONT_FILES = {
  vim.fs.joinpath(vim.env.HOME or "", "Library", "Fonts", "EldentreeSigils.otf"),
  "/Library/Fonts/EldentreeSigils.otf",
}

-- lores are loaded once, so a skin is only traded the first time
local worn = {}

--- Tells whether the font is installed where the terminal finds it.
---@return boolean
function M.installed()
  for _, path in ipairs(FONT_FILES) do
    if vim.uv.fs_stat(path) then
      return true
    end
  end
  return false
end

--- Tells whether the sigils can be drawn here.
---@return boolean
function M.drawable()
  return vim.g.eldentree_sigils ~= false
    and require("core.terminal").name() == "ghostty"
    and M.installed()
end

--- Trades a skin's Nerd Font glyphs for its sigils, when they can be drawn here. Wearing a skin twice
--- changes nothing, the traded glyphs are no longer there to trade.
---@param skin table changed in place
function M.wear(skin)
  if M.drawable() then
    actions.wear(skin, skin.sigils)
  end
end

local function wear_current()
  local lore = require("core.franchise").current()
  if worn[lore.name] then
    return
  end
  worn[lore.name] = true
  M.wear(lore.skin)
end

function M.setup()
  wear_current()
  -- set up before core/skin, so on a switch this runs before the skin dresses everything again
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("eldentree_sigils", { clear = true }),
    pattern = "EldentreeFranchise",
    callback = wear_current,
  })
end

return M
