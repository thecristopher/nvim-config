-- Damage numbers: every foe an edit fells pops its damage and its name beside the cursor line,
-- floats up a few rows and fades, the strongest first.
local actions = require("yggdrasil.cinema.actions")

local M = {}

local function paint_groups(strength)
  local p = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  vim.api.nvim_set_hl(0, "YggDamage", {
    fg = blend(p.yellow, p.base, strength),
    bg = p.base,
    bold = true,
    blend = math.floor((1 - strength) * 100 + 0.5),
  })
  vim.api.nvim_set_hl(0, "YggDamageName", {
    fg = blend(p.subtext0, p.base, strength),
    bg = p.base,
    italic = true,
    blend = math.floor((1 - strength) * 100 + 0.5),
  })
end

local function close(win)
  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_close, win, true)
  end
end

-- the cell right after the end of the cursor line, so the number never covers code
local function anchor(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local line =
    vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), cursor[1] - 1, cursor[1], false)[1]
  local pos = vim.fn.screenpos(win, cursor[1], math.max(#(line or ""), 1))
  return pos.row, pos.endcol + 3
end

local function float_up(text, row, col, width)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text.line })
  vim.api.nvim_buf_set_extmark(buf, vim.api.nvim_create_namespace("yggdrasil_damage"), 0, 0, {
    end_col = #text.number,
    hl_group = "YggDamage",
  })
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = row - 1,
    col = col,
    width = width,
    height = 1,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 120,
    noautocmd = true,
  })
  vim.wo[win].winblend = 1
  vim.wo[win].winhighlight = "Normal:YggDamageName"
  require("yggdrasil.motion").tween({
    duration = actions.DAMAGE_MS,
    easing = "linear",
    frame_ms = 33,
    on_frame = function(_, raw)
      if not vim.api.nvim_win_is_valid(win) then
        return
      end
      paint_groups(1 - raw * raw)
      local target = math.max(0, row - 1 - actions.damage_rise(raw))
      vim.api.nvim_win_set_config(win, { relative = "editor", row = target, col = col })
    end,
    on_done = function()
      close(win)
    end,
  })
end

--- Pops a damage number for every foe an edit just felled.
---@param win integer the window the edit happened in
---@param kills table<string, integer> felled count by bestiary key
---@param name_of fun(key: string): string names a foe from the lore
function M.show(win, kills, name_of)
  local row, col = anchor(win)
  if row == 0 then
    return
  end
  for index, key in ipairs(actions.strongest(kills)) do
    local number = tostring(actions.damage(key))
    local line = ("%s  %s"):format(number, name_of(key))
    local width = vim.api.nvim_strwidth(line)
    if col + width > vim.o.columns then
      col = math.max(0, vim.o.columns - width)
    end
    vim.defer_fn(function()
      float_up({ line = line, number = number }, row, col, width)
    end, (index - 1) * actions.DAMAGE_STAGGER)
  end
end

return M
