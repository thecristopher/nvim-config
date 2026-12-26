-- The toast a feat pops when it unlocks: a small card that slides in at the bottom right, above
-- the statusline and away from the notifications at the top, stays a moment and leaves, one at a
-- time when several unlock together. On a small window it waits for the notices to leave and comes
-- back later when one arrives over it. Stilled motion (or an expedition) turns it into a plain
-- notification.
local motion = require("yggdrasil.motion")
local actions = require("yggdrasil.feats.actions")

local M = {}

M.SLIDE_MS = 380
M.HOLD_MS = 4200
M.GAP_MS = 300
-- how often it looks for a notice in its way on a small window
M.LOOK_MS = 300

local ns = vim.api.nvim_create_namespace("yggdrasil_feats_toast")
local queue, showing = {}, false

--- Paints the toast's groups from the region's palette, on the fill every float wears.
function M.define_highlights()
  local p = require("yggdrasil.themes").palette()
  local float = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false })
  local bg = float.bg or p.mantle
  vim.api.nvim_set_hl(0, "YggFeatHeader", { fg = p.yellow, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "YggFeatName", { fg = p.text, bg = bg, bold = true })
  vim.api.nvim_set_hl(0, "YggFeatDesc", { fg = p.subtext0, bg = bg })
end

local function small()
  return require("yggdrasil.chrome.actions.notices").small(vim.o.columns, vim.o.lines)
end

local function card(feat)
  local icon = require("yggdrasil.hud.items").TROPHY_ICON
  local lines = actions.toast_lines(icon, feat, small())
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(line))
  end
  return lines, width
end

-- the row that rests the card on the statusline, borders included, or under the tab line when the
-- cursor's line is the one it would cover on a small window
local function row_for(height)
  local cursor = vim.fn.win_screenpos(0)[1] + vim.fn.winline() - 1
  local rest = math.max(0, vim.o.lines - vim.o.cmdheight - height - 3)
  return actions.toast_row(rest, cursor, small())
end

local function open(lines, width, col)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  for row, group in ipairs({ "YggFeatHeader", "YggFeatName", "YggFeatDesc" }) do
    if row <= #lines then
      vim.api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { line_hl_group = group })
    end
  end
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = row_for(#lines),
    col = col,
    width = width,
    height = #lines,
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    focusable = false,
    zindex = 240,
    noautocmd = true,
  })
  vim.wo[win].winhighlight = "Normal:YggFeatDesc"
  return win
end

local show_next

local function close_and_go_on(win)
  pcall(vim.api.nvim_win_close, win, true)
  vim.defer_fn(show_next, M.GAP_MS)
end

-- a notice that arrives on a small window takes the toast's place, the feat waits to be told again
local function yield_to_notices(win, feat)
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  if small() and require("yggdrasil.chrome.notify").busy() then
    table.insert(queue, 1, feat)
    return close_and_go_on(win)
  end
  vim.defer_fn(function()
    yield_to_notices(win, feat)
  end, M.LOOK_MS)
end

local function leave(win)
  vim.defer_fn(function()
    -- a toast that gave its place already called the next one
    if vim.api.nvim_win_is_valid(win) then
      close_and_go_on(win)
    end
  end, M.HOLD_MS)
end

local function slide(win, width)
  local row = vim.api.nvim_win_get_config(win).row
  local final = math.max(0, vim.o.columns - width - 3)
  local start = vim.o.columns
  motion.tween({
    duration = M.SLIDE_MS,
    easing = "out_cubic",
    on_frame = function(eased)
      if vim.api.nvim_win_is_valid(win) then
        local col = math.floor(start + (final - start) * eased + 0.5)
        vim.api.nvim_win_set_config(win, { relative = "editor", row = row, col = col })
      end
    end,
  })
end

show_next = function()
  if #queue > 0 and small() and require("yggdrasil.chrome.notify").busy() then
    showing = true
    return vim.defer_fn(show_next, M.LOOK_MS)
  end
  local feat = table.remove(queue, 1)
  showing = feat ~= nil
  if not feat then
    return
  end
  M.define_highlights()
  local lines, width = card(feat)
  local win = open(lines, width, vim.o.columns)
  if not feat.heard then
    feat.heard = true
    require("yggdrasil.sound").play_first({ "trophy", "grace" })
  end
  slide(win, width)
  leave(win)
  yield_to_notices(win, feat)
end

--- Announces an unlocked feat, after the ones already waiting.
---@param feat { header: string, name: string, desc: string }
function M.push(feat)
  if not motion.enabled() then
    return vim.notify(feat.name .. ": " .. feat.desc, vim.log.levels.INFO, { title = feat.header })
  end
  table.insert(queue, feat)
  if not showing then
    show_next()
  end
end

return M
