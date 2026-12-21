--- Draws one hint over empty cells without taking focus.
local M = {}
local api = vim.api
local actions = require("yggdrasil.instinct.actions")
local motion = require("yggdrasil.motion")
local active
local ns = api.nvim_create_namespace("YggInstinctText")

--- Releases only the window owned by the current hint.
function M.close()
  local old = active
  active = nil
  if not old then
    return
  end
  if old.fade then
    old.fade:stop()
  end
  if api.nvim_win_is_valid(old.win) then
    api.nvim_win_close(old.win, true)
  end
end

--- Defers dismissal until Neovim releases its input lock.
function M.on_input()
  local view = active
  if not view or view.closing then
    return
  end
  view.closing = true
  vim.schedule(function()
    if active == view then
      M.close()
    end
  end)
end

local function animate(view, ending)
  view.fade = motion.tween({
    duration = ending and 130 or 95,
    on_frame = function(t)
      if active == view and api.nvim_win_is_valid(view.win) then
        vim.wo[view.win].winblend = math.floor(65 * (ending and t or (1 - t)))
      end
    end,
    on_done = function()
      if ending and active == view then
        M.close()
      end
    end,
  })
end

local function locate(size)
  local win = api.nvim_get_current_win()
  local pos = api.nvim_win_get_position(win)
  local info = vim.fn.getwininfo(win)[1]
  local top = pos[1] + info.winbar
  local height = api.nvim_win_get_height(win)
  local width = api.nvim_win_get_width(win) - 2
  local function free(y, x)
    for col = x, x + size - 1 do
      if vim.fn.screenstring(top + y + 1, pos[2] + col + 1) ~= " " then
        return false
      end
    end
    return true
  end
  local row, col = actions.place(vim.fn.screenrow() - 1 - top, height, width, size, free)
  if row then
    return top + row, pos[2] + col
  end
end

local function format(rows, heading, budget)
  local line = heading and (" " .. heading .. "  ") or " "
  local keys = {}
  for _, item in ipairs(rows) do
    local next_line = line .. item.key .. " " .. item.label .. "   "
    if vim.fn.strdisplaywidth(next_line) <= budget then
      keys[#keys + 1] = { #line, #line + #item.key }
      line = next_line
    end
  end
  return line, keys
end

local function render(line, keys, row, col)
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "ygg_instinct"
  api.nvim_buf_set_lines(buf, 0, -1, false, { line })
  vim.bo[buf].modifiable = false
  for _, range in ipairs(keys) do
    api.nvim_buf_set_extmark(
      buf,
      ns,
      0,
      range[1],
      { end_col = range[2], hl_group = "YggInstinctKey" }
    )
  end
  local win = api.nvim_open_win(buf, false, {
    relative = "editor",
    row = row,
    col = col,
    width = vim.fn.strdisplaywidth(line),
    height = 1,
    style = "minimal",
    focusable = false,
    mouse = false,
    border = "none",
    zindex = 42,
    noautocmd = true,
  })
  vim.wo[win].winhighlight = "Normal:YggInstinct,NormalFloat:YggInstinct"
  return { win = win }
end

--- Shows the actions that fit, falling back to a message for explicit requests.
---@param rows table[]
---@param heading? string
---@param manual? boolean
---@return boolean
function M.show(rows, heading, manual)
  if #rows == 0 or vim.fn.pumvisible() == 1 then
    return false
  end
  M.close()
  local budget = math.min(92, api.nvim_win_get_width(0) - 2)
  local line, keys = format(rows, heading, budget)
  if #keys == 0 then
    line, keys = format(rows, nil, budget)
  end
  local row, col
  if #keys > 0 then
    row, col = locate(vim.fn.strdisplaywidth(line))
  end
  if not row then
    if manual then
      local text = format(rows, heading, math.max(0, vim.o.columns - 15))
      if vim.trim(text) == "" or vim.fn.strdisplaywidth(text) >= vim.o.columns - 12 then
        text = rows[1].key
      end
      api.nvim_echo({ { vim.trim(text), "Normal" } }, false, {})
    end
    return false
  end
  local view = render(line, keys, row, col)
  active = view
  animate(view, false)
  vim.defer_fn(function()
    if active == view then
      animate(view, true)
    end
  end, manual and 5400 or 3200)
  return true
end
return M
