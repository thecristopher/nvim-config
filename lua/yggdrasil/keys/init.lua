-- Keymap inspection uses the source buffer, not the picker window.
local M = {}
local active = false

--- Registers the effective keymap inspector.
function M.setup()
  active = true
  local modes = { "n", "i", "x", "s", "o", "t", "c" }
  vim.api.nvim_create_user_command("YggKeys", function(cmd)
    local buf = vim.api.nvim_get_current_buf()
    local inspector = require("yggdrasil.keys.inspector")
    if cmd.args == "" then
      return vim.ui.select(modes, { prompt = "Inspect mappings for mode" }, function(mode)
        if mode and active then
          inspector.open(buf, mode, false)
        end
      end)
    end
    if vim.tbl_contains(modes, cmd.args) then
      inspector.open(buf, cmd.args, false)
    else
      vim.notify("Choose n, i, x, s, o, t or c", vim.log.levels.WARN, { title = "Keys" })
    end
  end, {
    nargs = "?",
    complete = function()
      return modes
    end,
    desc = "Inspect effective global and buffer keymaps",
  })
end

function M.teardown()
  active = false
  vim.api.nvim_del_user_command("YggKeys")
  local inspector = package.loaded["yggdrasil.keys.inspector"]
  if inspector then
    inspector.close()
  end
end

return M
