-- A transient chapter heading above the picker. It never owns input or runs the underlying action.
local M = {}
local api = vim.api
local actions = require("yggdrasil.cinema.actions.route")
local ns = api.nvim_create_namespace("yggdrasil_route")
local active

--- Retire the previous heading before another action or a change of layout.
function M.stop()
  local state = active
  if not state then
    return
  end
  active = nil
  if state.tween then
    state.tween:stop()
  end
  if api.nvim_win_is_valid(state.win) then
    api.nvim_win_close(state.win, true)
  end
end

local function colors()
  local p = require("yggdrasil.themes").palette()
  local shades = { Rest = p.overlay1, Path = p.peach, Light = p.yellow, Name = p.text }
  for key, color in pairs(shades) do
    api.nvim_set_hl(0, "YggRoute" .. key, { bg = p.crust, fg = color, bold = key == "Light" })
  end
end

local function put(buf, row, col, text, group, priority)
  api.nvim_buf_set_extmark(buf, ns, row + 1, 0, {
    virt_text = { { text, "YggRoute" .. group } },
    virt_text_win_col = col,
    priority = priority,
  })
end

local function paint(state, t)
  if state ~= active or not api.nvim_win_is_valid(state.win) then
    return
  end
  local frame = actions.frame(state.step, state.width, t)
  vim.wo[state.win].winblend = frame.blend
  local buf = state.buf
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local edge = math.max(1, frame.stops[1].col - 12)
  put(buf, 1, edge, ("─"):rep(state.width - 2 * edge), "Rest", 100)
  local tail = math.min(frame.tail, math.max(0, frame.light - 1))
  if tail > 0 then
    put(buf, 1, frame.light - tail, ("━"):rep(tail), "Path", 110)
  end
  for i, stop in ipairs(frame.stops) do
    local color = i == state.step and "Light" or "Rest"
    put(buf, 0, stop.left, stop.label, color, 120)
    put(buf, 1, stop.col, "◇", color, 120)
  end
  put(buf, 1, frame.light, "◆", "Light", 130)
  put(buf, 2, state.left, state.caption, "Name", 100)
end

--- Keep the comparison accurate while the picker moves, without restarting its entrance.
---@param branch string
---@param base? string
function M.compare(branch, base)
  if not active or active.step ~= 3 then
    return
  end
  active.caption = actions.caption(branch, base, math.min(92, active.width - 6))
  active.left = math.floor((active.width - vim.fn.strdisplaywidth(active.caption)) / 2)
end

--- Name the current Git operation without holding up its picker or background request.
---@param step integer
---@param branch string
---@param base? string
function M.show(step, branch, base)
  M.stop()
  if
    not require("yggdrasil.cinema").enabled()
    or vim.o.columns < 54
    or vim.o.lines < 24
    or not require("yggdrasil.motion").focused()
    or require("yggdrasil.signpost").traveling()
    or vim.fn.reg_executing() ~= ""
  then
    return
  end
  local width = vim.o.columns
  local caption = actions.caption(branch, base, math.min(92, width - 6))
  colors()
  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  api.nvim_buf_set_lines(buf, 0, -1, false, { "", "", "", "", "" })
  local win = api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = vim.o.columns,
    height = 5,
    focusable = false,
    style = "minimal",
    noautocmd = true,
    border = "none",
    zindex = 170,
  })
  vim.wo[win].winhighlight = "Normal:YggRouteRest,NormalFloat:YggRouteRest"
  local state = {
    win = win,
    buf = buf,
    width = width,
    step = step,
    caption = caption,
    left = math.floor((width - vim.fn.strdisplaywidth(caption)) / 2),
  }
  active = state
  state.tween = require("yggdrasil.motion").tween({
    duration = 1650,
    frame_ms = 33,
    on_frame = function(_, t)
      paint(state, t)
    end,
    on_done = function()
      if active == state then
        M.stop()
      end
    end,
  })
end

return M
