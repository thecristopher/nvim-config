-- Buffer transitions: when a window moves to another buffer, the page it showed stays on top for a
-- moment and burns away from left to right, a glowing ragged edge sweeping across, uncovering the
-- new buffer underneath.
local actions = require("yggdrasil.cinema.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_transition")
-- what the last window left showed, taken on BufLeave while it still shows it
local left
local playing

local function describe(win, buf)
  return {
    win = win,
    buf = buf,
    buftype = vim.bo[buf].buftype,
    floating = vim.api.nvim_win_get_config(win).relative ~= "",
  }
end

--- Remembers the page a window shows as the cursor leaves its buffer.
function M.remember()
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  left = describe(win, buf)
  if left.floating or left.buftype ~= "" then
    return
  end
  local info = vim.fn.getwininfo(win)[1]
  left.textoff = info.textoff
  left.width = info.width - info.textoff
  left.height = info.height
  left.filetype = vim.bo[buf].filetype
  left.lines = vim.api.nvim_buf_get_lines(buf, info.topline - 1, info.botline, false)
  left.leftcol = vim.fn.winsaveview().leftcol
end

local function close(state)
  if not state then
    return
  end
  if state.tween then
    state.tween:stop()
  end
  if vim.api.nvim_win_is_valid(state.win) then
    pcall(vim.api.nvim_win_close, state.win, true)
  end
end

-- the lines as the window showed them, cut at the left column and padded to the full width so the
-- overlay always has cells to sit on
local function page_lines(page)
  local lines = {}
  for row = 1, page.height do
    local text = (page.lines[row] or ""):gsub("\t", (" "):rep(vim.bo.tabstop))
    text = vim.fn.strcharpart(text, page.leftcol, page.width)
    lines[row] = text .. (" "):rep(math.max(0, page.width - vim.api.nvim_strwidth(text)))
  end
  return lines
end

local function paint_groups()
  local p = require("yggdrasil.themes").palette()
  vim.api.nvim_set_hl(0, "YggBurnt", { bg = p.base, blend = 100 })
  local embers = { p.red, p.peach, p.yellow }
  for step, color in ipairs(embers) do
    vim.api.nvim_set_hl(0, "YggBurn" .. step, { fg = color, bg = p.base })
  end
end

local function open_page(page, lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  local lang = vim.treesitter.language.get_lang(page.filetype or "")
  if lang then
    pcall(vim.treesitter.start, buf, lang)
  end
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "win",
    win = page.win,
    row = 0,
    col = page.textoff,
    width = page.width,
    height = page.height,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 20,
    noautocmd = true,
  })
  -- any winblend switches on per cell blending, so the burnt cells can turn fully see through
  vim.wo[win].winblend = 1
  vim.wo[win].wrap = false
  return buf, win
end

local function burn(state, raw)
  for row = 1, state.page.height do
    local burnt = actions.burnt(row, state.page.height, state.page.width, raw, state.ragged[row])
    local id = state.marks[row]
    state.marks[row] = vim.api.nvim_buf_set_extmark(state.buf, ns, row - 1, 0, {
      id = id,
      virt_text = actions.burn_chunks(burnt, state.page.width),
      virt_text_pos = "overlay",
      priority = 300,
    })
  end
end

--- Whether a page is burning away right now.
---@return boolean
function M.playing()
  return playing ~= nil
end

--- Burns the page the window left away over the buffer it shows now.
function M.play()
  local win = vim.api.nvim_get_current_win()
  local page = left
  left = nil
  if not actions.transitions(page, describe(win, vim.api.nvim_get_current_buf())) then
    return
  end
  if not page.lines or page.width <= 0 or page.height <= 0 then
    return
  end
  close(playing)
  paint_groups()
  local buf, float = open_page(page, page_lines(page))
  local state = {
    buf = buf,
    win = float,
    page = page,
    marks = {},
    ragged = actions.ragged_edges(page.height, vim.uv.now()),
  }
  playing = state
  state.tween = require("yggdrasil.motion").tween({
    duration = actions.TRANSITION_MS,
    easing = "in_out_sine",
    on_frame = function(eased)
      if vim.api.nvim_buf_is_valid(state.buf) then
        burn(state, eased)
      end
    end,
    on_done = function()
      close(state)
      if playing == state then
        playing = nil
      end
    end,
  })
end

return M
