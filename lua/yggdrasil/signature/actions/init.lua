-- The pure side of a skin's signature: the color that stays the same under every costume, made
-- readable on the page of the hour, and the groups her monogram, kiss and handwritten name wear.
local themes = require("yggdrasil.themes.actions")

local M = {}

--- The signature's color on a page: its own hue whatever the region, lifted until it reads.
---@param signature { color: string }
---@param page string "#RRGGBB" the palette's base
---@return string "#RRGGBB"
function M.color(signature, page)
  return themes.accent(signature.color, 0, page)
end

--- The highlight groups of the signature: the handwritten name in italics, which Ghostty draws in
--- the skin's handwritten italic font, and the marks in bold.
---@param signature { color: string }
---@param page string "#RRGGBB" the palette's base
---@return table<string, table> groups for nvim_set_hl
function M.groups(signature, page)
  local color = M.color(signature, page)
  return {
    YggSignature = { fg = color, italic = true },
    YggSignatureMark = { fg = color, bold = true },
  }
end

return M
