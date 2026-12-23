-- Keep images in editor coordinates even before a new float has drawn its border.
local M = {}

--- Place a portrait or sleeve inside the panel's one cell border.
---@param win integer
---@param box table
---@return table
function M.anchor(win, box)
  local config = vim.api.nvim_win_get_config(win)
  return vim.tbl_extend("force", box, {
    relative = "editor",
    row = config.row + 1 + box.row,
    col = config.col + 1 + box.col,
    zindex = config.zindex + 1,
  })
end

--- Bring the surface into focus without moving the image or its text.
---@param win integer
function M.focus(win)
  require("yggdrasil.chrome.surface").focus(win)
end

return M
