-- The letterbox: two black bars slide in from the top and the bottom of the editor for the length
-- of a big moment, like a cutscene, and slide back out as it ends.
local actions = require("yggdrasil.cinema.actions")

local M = {}

local scene

local function close(state)
  if not state then
    return
  end
  if state.tween then
    state.tween:stop()
  end
  for _, win in ipairs(state.wins) do
    if vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end
end

-- the editor's rows without the command line, where the bars belong
local function screen_rows()
  return vim.o.lines - vim.o.cmdheight
end

local function bar_config(top, rows)
  local lines = screen_rows()
  return {
    relative = "editor",
    row = top and 0 or lines - math.max(rows, 1),
    col = 0,
    width = vim.o.columns,
    height = math.max(rows, 1),
    hide = rows == 0,
  }
end

local function open_bar(top)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local config = vim.tbl_extend("force", bar_config(top, 0), {
    style = "minimal",
    border = "none",
    focusable = false,
    -- under the banner (250) so the words stay on top of the cutscene
    zindex = 240,
    noautocmd = true,
  })
  local win = vim.api.nvim_open_win(buf, false, config)
  vim.wo[win].winhighlight = "Normal:YggLetterbox"
  return win
end

--- Plays the cutscene bars for a moment.
---@param duration integer ms the scene lasts, bars sliding in and out included
function M.play(duration)
  close(scene)
  vim.api.nvim_set_hl(0, "YggLetterbox", { bg = require("yggdrasil.themes").palette().crust })
  local state = { wins = { open_bar(true), open_bar(false) } }
  scene = state
  state.tween = require("yggdrasil.motion").tween({
    duration = duration,
    easing = "linear",
    frame_ms = 33,
    on_frame = function(_, raw)
      local rows = actions.letterbox_rows(screen_rows(), raw)
      for index, win in ipairs(state.wins) do
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_set_config(win, bar_config(index == 1, rows))
        end
      end
    end,
    on_done = function()
      close(state)
      if scene == state then
        scene = nil
      end
    end,
  })
end

return M
