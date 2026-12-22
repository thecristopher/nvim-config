-- The float a whole screen scene plays on, over everything but the title screen and the opening.
local M = {}

--- Fills a page with blank rows, so every row can hold its marks.
---@param buf integer
---@param width integer
---@param height integer
function M.clear(buf, width, height)
  local rows = {}
  for row = 1, height do
    rows[row] = (" "):rep(width)
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, rows)
end

--- Opens the stage, see through until its scene draws.
---@return { buf: integer, win: integer, width: integer, height: integer }
function M.open()
  local width, height = vim.o.columns, vim.o.lines
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  M.clear(buf, width, height)
  vim.api.nvim_set_hl(0, "YggPremiereNight", { bg = require("yggdrasil.opening.tree").night() })
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = width,
    height = height,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = require("yggdrasil.signpost").ZINDEX,
    noautocmd = true,
  })
  vim.wo[win].winblend = 100
  vim.wo[win].winhighlight = "Normal:YggPremiereNight"
  return { buf = buf, win = win, width = width, height = height }
end

--- Gives the screen back.
---@param state { buf: integer, win: integer }
function M.close(state)
  pcall(vim.api.nvim_win_close, state.win, true)
  pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
end

return M
