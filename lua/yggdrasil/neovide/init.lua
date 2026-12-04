-- Neovide: when Yggdrasil runs inside Neovide instead of a terminal, the franchise dresses it the
-- way yggdrasil/terminal dresses Ghostty: cursor particles (pixiedust, railgun, sonicboom), blurred floats
-- that cast shadows, a gliding scroll, the franchise's font and its opacity. Motion's switch stills
-- every Neovide animation too. A region whose skin names its own particles brings them along. Does
-- nothing outside Neovide.
local actions = require("yggdrasil.neovide.actions")

local M = {}

local function apply()
  local terminal = require("yggdrasil.franchise").current().skin.terminal or {}
  local still = vim.g.yggdrasil_motion == false
  for key, value in pairs(actions.settings(terminal, still)) do
    vim.g[key] = value
  end
  local font = actions.guifont(terminal)
  if font then
    vim.o.guifont = font
  end
end

function M.setup()
  if not vim.g.neovide then
    return
  end
  apply()
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("yggdrasil_neovide", { clear = true }),
    pattern = { "YggdrasilFranchise", "YggdrasilRegionSettled", "YggdrasilMotion" },
    callback = apply,
  })
end

return M
