-- The editor's chrome in the franchise in use: the mode badge, the gutter, the ruler, the
-- notifications, the pickers, the command line and the glint every save sends over the statusline. Words come from lore.chrome, shapes from the skin.
local M = {}

---The current mode's name in the franchise in use, for the statusline.
---@return string
function M.label()
  return require("yggdrasil.chrome.modes").label()
end

---The franchise's status piece for the statusline: the grace, the ECG or the heartbeat,
---each painted with its own groups.
---@return string
function M.status()
  if require("yggdrasil.skin").presentation().surface then
    return require("yggdrasil.chrome.condition").statusline()
  end
  local mechanic = require("yggdrasil.franchise").mechanic("status")
  return require(require("yggdrasil.chrome.actions").status_module(mechanic)).statusline()
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_chrome", { clear = true })
  require("yggdrasil.chrome.art").setup(group)
  require("yggdrasil.chrome.notify").setup()
  require("yggdrasil.chrome.surface").setup(group)
  require("yggdrasil.chrome.condition").setup(group)
  require("yggdrasil.chrome.preview").setup()
  require("yggdrasil.chrome.pulse").setup(group)
  require("yggdrasil.chrome.modes").setup(group)
  require("yggdrasil.chrome.gutter").setup(group)
  require("yggdrasil.chrome.ruler").setup(group)
  require("yggdrasil.chrome.cmdline").setup(group)
  require("yggdrasil.chrome.glint").setup(group)
end

return M
