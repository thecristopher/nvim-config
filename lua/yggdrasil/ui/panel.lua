-- A read-only panel with a stable buffer, keyboard shortcuts and bounded placement.
local M = {}
local api = vim.api
--- Centers a panel within the available terminal cells.
---@param columns integer
---@param lines integer
---@param width integer
---@param height integer
---@return table
function M.geometry(columns, lines, width, height)
  width = math.max(1, math.min(width, columns - 4))
  height = math.max(1, math.min(height, lines - 5))
  return {
    relative = "editor",
    row = math.max(0, math.floor((lines - height - 2) / 2)),
    col = math.max(0, math.floor((columns - width - 2) / 2)),
    width = width,
    height = height,
  }
end

--- Fits the panel's decorated captions without splitting combining characters.
---@param place table
---@param title string
---@param footer string
---@return table
function M.captions(place, title, footer)
  local fit = require("yggdrasil.ui.text").fit
  place.title = fit(" " .. title .. " ", place.width)
  place.title_pos = "center"
  place.footer = fit(" " .. footer .. " ", place.width)
  place.footer_pos = "right"
  return place
end

--- The width a panel's lines ask for, with room to breathe and its captions whole.
---@param lines string[]
---@param captions string[] the title and the footer
---@return integer
function M.width(lines, captions)
  local wanted = 40
  for _, line in ipairs(lines) do
    wanted = math.max(wanted, vim.fn.strdisplaywidth(line) + 2)
  end
  for _, caption in ipairs(captions) do
    wanted = math.max(wanted, vim.fn.strdisplaywidth(caption) + 4)
  end
  return math.min(wanted, 100)
end

--- Opens a read only panel and returns its window and buffer.
---@param opts table
---@return integer, integer
function M.open(opts)
  local parent = api.nvim_get_current_win()
  local source = api.nvim_get_current_buf()
  local skin = require("yggdrasil.skin")
  local buf = api.nvim_create_buf(false, true)
  local function bounds()
    local title, footer = skin.title(opts.title), opts.footer or "q close"
    local width = opts.width or M.width(opts.lines, { title, footer })
    local place = M.geometry(vim.o.columns, vim.o.lines, width, opts.height or #opts.lines)
    M.captions(place, title, footer)
    place.footer_pos = opts.footer_pos or place.footer_pos
    return place
  end
  local place = bounds()
  place.style = "minimal"
  place.border = skin.border()
  place.zindex = math.max(120, (api.nvim_win_get_config(parent).zindex or 0) + 1)
  vim.bo[buf].bufhidden = "wipe"
  api.nvim_buf_set_lines(buf, 0, -1, false, opts.lines)
  vim.bo[buf].modifiable = false
  local win = api.nvim_open_win(buf, true, place)
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = true
  if opts.stationary then
    require("yggdrasil.chrome.surface").focus(win)
  else
    require("yggdrasil.chrome.surface").enter(win)
  end
  local function close()
    if api.nvim_win_is_valid(win) and api.nvim_win_get_buf(win) == buf then
      require("yggdrasil.chrome.surface").stop(win)
      local focused = api.nvim_get_current_win() == win
      api.nvim_win_close(win, true)
      -- Closing a nested float normally sends focus back to a regular window.
      if
        focused
        and api.nvim_win_is_valid(parent)
        and api.nvim_win_get_buf(parent) == source
        and api.nvim_win_get_tabpage(parent) == api.nvim_get_current_tabpage()
        and api.nvim_get_current_win() ~= parent
      then
        api.nvim_set_current_win(parent)
      end
    end
  end
  local bindings = vim.tbl_extend("force", { q = close, ["<Esc>"] = close }, opts.keys or {})
  for key, action in pairs(bindings) do
    vim.keymap.set("n", key, function()
      action(api.nvim_win_get_cursor(win)[1], close)
    end, { buffer = buf, nowait = true, silent = true })
  end
  local id = api.nvim_create_autocmd("VimResized", {
    callback = function()
      if not api.nvim_win_is_valid(win) or api.nvim_win_get_buf(win) ~= buf then
        return true
      end
      require("yggdrasil.chrome.surface").stop(win)
      api.nvim_win_set_config(win, bounds())
      if opts.on_resize then
        opts.on_resize(win, buf)
      end
    end,
  })
  api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      pcall(api.nvim_del_autocmd, id)
    end,
  })
  return win, buf
end
return M
