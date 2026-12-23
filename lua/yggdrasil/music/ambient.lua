-- Keep the glow local to the music window and reuse its motion clock.
local themes = require("yggdrasil.themes.actions")
local M = {}

--- Blend a moving edge and a subtle background from the cover tint.
---@param base string
---@param accent string
---@param ms number
---@return string, string
function M.colors(base, accent, ms)
  local strength = (1 + math.sin(ms / 1200)) / 2
  return themes.blend(accent, base, 0.06 + strength * 0.04),
    themes.blend(accent, base, 0.5 + strength * 0.5)
end

--- Update the glow without changing the editor's palette.
---@param win integer
---@param ms number
function M.paint(win, ms)
  local p = require("yggdrasil.themes").palette()
  local color = vim.api.nvim_get_hl(0, { name = "YggMusicTitle", link = false }).fg
  local bg, edge = M.colors(p.base, color and ("#%06x"):format(color) or p.yellow, ms)
  vim.api.nvim_set_hl(0, "YggMusicGlow", { bg = bg, fg = p.text })
  vim.api.nvim_set_hl(0, "YggMusicEdge", { bg = bg, fg = edge })
  vim.api.nvim_set_hl(0, "YggMusicCaption", { bg = bg, fg = p.text, bold = true })
  local mappings =
    "Normal:YggMusicGlow,NormalFloat:YggMusicGlow,FloatBorder:YggMusicEdge,FloatTitle:YggMusicCaption,FloatFooter:YggMusicGlow"
  if vim.wo[win].winhighlight ~= mappings then
    vim.wo[win].winhighlight = mappings
  end
end
return M
