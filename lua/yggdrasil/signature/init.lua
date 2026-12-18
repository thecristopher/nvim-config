-- The signature a skin can carry under every region (`skin.signature`): a name, a color that never
-- rotates with the costume, a monogram and a kiss. yggdrasil/skin lays the marks over each region's,
-- this module paints the groups they wear, and the HUD, the backdrop and the light meter sign with it.
local actions = require("yggdrasil.signature.actions")

local M = {}

--- The signature of the skin in use.
---@return { name: string, color: string, monogram: string, kiss: string }|nil nil when it has none
function M.current()
  return require("yggdrasil.skin").current().signature
end

local function paint()
  local signature = M.current()
  if not signature then
    return
  end
  local page = require("yggdrasil.themes").palette().base
  for name, spec in pairs(actions.groups(signature, page)) do
    vim.api.nvim_set_hl(0, name, spec)
  end
end

function M.setup()
  paint()
  local group = vim.api.nvim_create_augroup("yggdrasil_signature", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = paint })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilFranchise",
    callback = paint,
  })
end

return M
