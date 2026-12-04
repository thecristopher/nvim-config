-- The floats an item opens over the HUD: its details beside the slot, the safe room's file reader
-- turned a page at a time, and the toast that rises when an item is used.
local actions = require("yggdrasil.hud.actions")
local world = require("yggdrasil.hud.world")

local M = {}

local toast_ns = vim.api.nvim_create_namespace("yggdrasil_hud_toast")

-- the head of a file, read for the safe room's file reader
local READER_HEAD = 400
-- the word that floats over the Roundtable for a moment when you use an item, like an item obtained
local TOAST_MS = 900

local function float_buffer(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(
    buf,
    0,
    -1,
    false,
    vim.tbl_map(function(line)
      return " " .. line
    end, lines)
  )
  vim.bo[buf].modifiable = false
  return buf
end

-- the keys that close a float, and the portrait stepping aside while it is open, since the
-- terminal paints images over every window
local function close_on(buf, win, keys)
  for _, key in ipairs(keys) do
    vim.keymap.set("n", key, function()
      pcall(vim.api.nvim_win_close, win, true)
    end, { buffer = buf, nowait = true })
  end
  local hud = require("yggdrasil.hud")
  hud.hide_portrait(true)
  vim.api.nvim_create_autocmd("WinClosed", {
    pattern = tostring(win),
    once = true,
    callback = function()
      vim.schedule(function()
        hud.hide_portrait(false)
      end)
    end,
  })
end

--- Where a window's cursor sits on the screen, so a float can open beside it instead of over it.
---@param win integer
---@param buf integer
---@return { row: integer, col: integer }
function M.cursor_on_screen(win, buf)
  local origin = vim.api.nvim_win_get_position(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local line = vim.api.nvim_buf_get_lines(buf, cursor[1] - 1, cursor[1], false)[1] or ""
  local col = vim.api.nvim_strwidth(line:sub(1, cursor[2]))
  return { row = origin[1] + cursor[1] - 1, col = origin[2] + col }
end

--- Shows an item's details in a float beside the selected slot.
---@param title string
---@param lines string[]|nil
---@param anchor { row: integer, col: integer }|nil the selected slot on screen
function M.show_details(title, lines, anchor)
  if not lines or #lines == 0 then
    return
  end
  local width = 30
  for _, line in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(line) + 2)
  end
  width = math.min(width, vim.o.columns - 8)
  local height = math.min(#lines, vim.o.lines - 8)
  local place = actions.float_beside(
    anchor,
    { width = width + 2, height = height + 2 },
    { columns = vim.o.columns, lines = vim.o.lines, gap = 18 }
  )
  local buf = float_buffer(lines)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    title = " " .. require("yggdrasil.skin").title(title) .. " ",
    title_pos = "center",
    width = width,
    height = height,
    row = place.row,
    col = place.col,
  })
  close_on(buf, win, { "q", "<Esc>", "K" })
end

--- The first lines of a file, empty when it cannot be read.
---@param path string|nil
---@return string[]
function M.file_head(path)
  if not path or vim.fn.filereadable(path) == 0 then
    return {}
  end
  local ok, lines = pcall(vim.fn.readfile, path, "", READER_HEAD)
  return ok and lines or {}
end

--- The safe room's file reader: the item's details and the file itself, a page at a time, turned
--- with h and l like the files of the old games.
---@param title string
---@param lines string[]
---@param on_turn fun() called on every page turned
function M.show_reader(title, lines, on_turn)
  local width = math.min(76, vim.o.columns - 8)
  local height = math.max(6, math.min(20, vim.o.lines - 10))
  local pages = actions.pages(lines, width - 2, height)
  local page = 1
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    title = " " .. require("yggdrasil.skin").title(title) .. " ",
    title_pos = "center",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
  })
  local function turn(step)
    page = actions.clamp(page + step, 1, #pages)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, pages[page])
    vim.bo[buf].modifiable = false
    vim.api.nvim_win_set_config(win, {
      footer = (" ◀ %d / %d ▶ "):format(page, #pages),
      footer_pos = "center",
    })
    if step ~= 0 then
      on_turn()
    end
  end
  turn(0)
  for keys, step in pairs({ [{ "l", "<Right>", "j" }] = 1, [{ "h", "<Left>", "k" }] = -1 }) do
    for _, key in ipairs(keys) do
      vim.keymap.set("n", key, function()
        turn(step)
      end, { buffer = buf, nowait = true })
    end
  end
  close_on(buf, win, { "q", "<Esc>", "K" })
end

--- The word that floats over the Roundtable for a moment when an item is used.
---@param item table
function M.toast(item)
  local word = world.lore().used
  if world.style() ~= "roundtable" or not word or not item.name then
    return
  end
  local text = (" %s  ·  %s "):format(word, item.name)
  local width = vim.api.nvim_strwidth(text)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
  vim.api.nvim_buf_set_extmark(buf, toast_ns, 0, 0, { end_col = #text, hl_group = "YggHudTitle" })
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, {
    relative = "editor",
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    focusable = false,
    noautocmd = true,
    zindex = 250,
    width = width,
    height = 1,
    row = math.floor(vim.o.lines / 3),
    col = math.floor((vim.o.columns - width) / 2),
  })
  if ok then
    vim.defer_fn(function()
      pcall(vim.api.nvim_win_close, win, true)
    end, TOAST_MS)
  end
end

return M
