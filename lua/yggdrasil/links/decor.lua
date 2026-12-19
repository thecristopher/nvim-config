-- Every url on screen, in any buffer, wears YggLink so it reads as something to click, and leaves
-- spell checking alone, which would otherwise curl a misspelled red line under it. Drawn as
-- ephemeral extmarks while each line is painted, so nothing is stored and only visible lines pay.
local actions = require("yggdrasil.links.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_links_decor")

-- a minified file's single line is not worth scanning on every redraw
local MAX_LINE_BYTES = 4000

local function on_line(_, _, buf, row)
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
  if not line or #line > MAX_LINE_BYTES or not line:find("://", 1, true) then
    return
  end
  for _, link in ipairs(actions.urls_in(line)) do
    pcall(vim.api.nvim_buf_set_extmark, buf, ns, row, link.first - 1, {
      end_col = link.last,
      hl_group = "YggLink",
      spell = false,
      ephemeral = true,
      priority = 150,
    })
  end
end

function M.setup()
  vim.api.nvim_set_decoration_provider(ns, {
    on_win = function()
      return true
    end,
    on_line = on_line,
  })
end

return M
