-- The lantern: only the lines around the cursor keep their light, the rest of the window fades into
-- the dark in steps, so reading code feels like walking a dark hall with a lamp. Off until :Lantern.
local actions = require("yggdrasil.cinema.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_lantern")
local group = vim.api.nvim_create_augroup("yggdrasil_lantern", { clear = true })
local lit = false
-- the buffer the dark was last drawn on, cleared when the cursor leaves it
local dressed

local function paint_groups()
  local p = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  for level, keep in ipairs(actions.LANTERN_KEEP) do
    vim.api.nvim_set_hl(0, "YggLantern" .. level, { fg = blend(p.text, p.base, keep) })
  end
end

local function clear()
  if dressed and vim.api.nvim_buf_is_valid(dressed) then
    vim.api.nvim_buf_clear_namespace(dressed, ns, 0, -1)
  end
  dressed = nil
end

-- only the visible lines, so a long file costs the same as a short one
local function draw()
  clear()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" then
    return
  end
  local cursor = vim.fn.line(".")
  local last = vim.fn.line("w$")
  for line = vim.fn.line("w0"), last do
    local level = actions.lantern_level(math.abs(line - cursor))
    if level > 0 then
      -- above treesitter and semantic tokens, so the dark wins over every syntax color
      vim.api.nvim_buf_set_extmark(buf, ns, line - 1, 0, {
        end_row = line,
        hl_group = "YggLantern" .. level,
        priority = 300,
        strict = false,
      })
    end
  end
  dressed = buf
end

--- Tells whether the lantern is lit.
---@return boolean
function M.lit()
  return lit
end

--- Lights the lantern or puts it out.
function M.toggle()
  lit = not lit
  vim.api.nvim_clear_autocmds({ group = group })
  if not lit then
    clear()
    return
  end
  paint_groups()
  draw()
  vim.api.nvim_create_autocmd({
    "CursorMoved",
    "CursorMovedI",
    "WinScrolled",
    "WinResized",
    "VimResized",
    "BufEnter",
    "WinEnter",
  }, { group = group, callback = draw })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = paint_groups,
  })
end

return M
