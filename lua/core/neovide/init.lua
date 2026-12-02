-- Neovide: when Eldentree runs inside Neovide instead of a terminal, the franchise dresses it the
-- way core/terminal dresses Ghostty: cursor particles (pixiedust, railgun, sonicboom), blurred floats
-- that cast shadows, a gliding scroll, the franchise's font and its opacity. Motion's switch stills
-- every Neovide animation too. A region whose skin names its own particles brings them along. Does
-- nothing outside Neovide.
local actions = require("core.neovide.actions")

local M = {}

local function apply()
  local terminal = require("core.franchise").current().skin.terminal or {}
  local still = vim.g.eldentree_motion == false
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
    group = vim.api.nvim_create_augroup("eldentree_neovide", { clear = true }),
    pattern = { "EldentreeFranchise", "EldentreeRegionSettled", "EldentreeMotion" },
    callback = apply,
  })
end

return M
