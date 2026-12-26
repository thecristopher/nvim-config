-- The combat flourishes, drawn the franchise's way from its skin.combat:
--   lock on  after F12 lands, a reticle closes on the symbol, a laser sight sweeps to it, or the
--            follow spot finds it (skin.combat.lockon)
--   parry    a diagnostic your edit cleared flashes its line with the parry glyph (from yggdrasil/bestiary)
--   rewind   an undo or redo of several lines sweeps them bottom up with the rewind glyph
--   pulse    the search match the cursor lands on glows and settles
--   coin     a staged hunk sends the world's currency flying to the rune counter
--   pickup   a win (a green suite, a PR opened) slides an "obtained" toast in at the bottom left
-- Everything runs on yggdrasil/motion's clock and is skipped while motion is stilled.
-- vim.g.yggdrasil_combat = false turns every flourish off.
local actions = require("yggdrasil.combat.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_combat")

local function enabled()
  return vim.g.yggdrasil_combat ~= false and require("yggdrasil.motion").enabled()
end

local function combat()
  return require("yggdrasil.skin").current().combat
end

local function palette()
  return require("yggdrasil.themes").palette()
end

local function blend(fg, bg, alpha)
  return require("yggdrasil.themes.actions").blend(fg, bg, alpha)
end

local function close(win)
  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_close, win, true)
  end
end

-- a borderless one line float that takes no focus and lets clicks through
local function float(text, row, col, group, zindex)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, {
    relative = "editor",
    row = math.max(0, row),
    col = math.max(0, col),
    width = math.max(1, vim.api.nvim_strwidth(text)),
    height = 1,
    style = "minimal",
    -- winborder would frame every float, these are single cells
    border = "none",
    focusable = false,
    mouse = false,
    noautocmd = true,
    zindex = zindex or 200,
  })
  if not ok then
    return nil
  end
  vim.wo[win].winhighlight = "Normal:" .. group
  return win
end

-- the symbol under the cursor as screen cells, nil when the cursor sits on nothing
local function word_on_screen()
  local line = vim.api.nvim_get_current_line()
  local word = actions.word_at(line, vim.api.nvim_win_get_cursor(0)[2])
  if not word then
    return nil
  end
  local pos = vim.fn.screenpos(0, vim.fn.line("."), word.start + 1)
  if pos.row == 0 then
    return nil
  end
  return { row = pos.row - 1, col = pos.col - 1, width = word.width, start = word.start }
end

local function lock_reticle(word)
  local p = palette()
  vim.api.nvim_set_hl(0, "YggLockOn", { fg = p.yellow, bg = p.base, bold = true })
  local corners = combat().reticle
  -- one cell per corner, so nothing but the four corners ever covers the code
  local wins = {}
  for index, corner in ipairs(corners) do
    wins[index] = float(corner, word.row, word.col, "YggLockOn", 190)
  end
  local function place(t)
    local box = actions.reticle_box(word, t)
    for index, spot in ipairs(actions.corner_cells(box)) do
      local win = wins[index]
      if win and vim.api.nvim_win_is_valid(win) then
        pcall(vim.api.nvim_win_set_config, win, {
          relative = "editor",
          row = math.max(0, spot.row),
          col = math.max(0, spot.col),
        })
      end
    end
  end
  place(0)
  require("yggdrasil.motion").tween({
    duration = actions.LOCKON_MS,
    easing = "out_cubic",
    on_frame = place,
    on_done = function()
      vim.defer_fn(function()
        for _, win in pairs(wins) do
          close(win)
        end
      end, actions.LOCKON_HOLD_MS)
    end,
  })
end

local function glow_word(buf, line, start, width, color, duration)
  vim.api.nvim_set_hl(0, "YggLockGlow", { bg = color, bold = true })
  local id = vim.api.nvim_buf_set_extmark(buf, ns, line, start, {
    end_col = start + width,
    hl_group = "YggLockGlow",
    priority = 210,
  })
  local base = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  require("yggdrasil.motion").fade_hl("YggLockGlow", { bg = base.bg }, { duration = duration })
  vim.defer_fn(function()
    pcall(vim.api.nvim_buf_del_extmark, buf, ns, id)
  end, duration + 50)
end

local function lock_laser(word)
  local p = palette()
  vim.api.nvim_set_hl(0, "YggLaser", { fg = p.red, bg = p.base, blend = 0, bold = true })
  local info = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1]
  local from = info.wincol + info.textoff - 1
  local dot = float("●", word.row, from, "YggLaser", 190)
  require("yggdrasil.motion").tween({
    duration = actions.LOCKON_MS,
    easing = "out_cubic",
    on_frame = function(t)
      if dot and vim.api.nvim_win_is_valid(dot) then
        local col = actions.laser_col(from, word.col - 1, t)
        pcall(vim.api.nvim_win_set_config, dot, { relative = "editor", row = word.row, col = col })
      end
    end,
    on_done = function()
      vim.defer_fn(function()
        close(dot)
      end, actions.LOCKON_HOLD_MS)
    end,
  })
  local buf, line = vim.api.nvim_get_current_buf(), vim.fn.line(".") - 1
  glow_word(buf, line, word.start, word.width, blend(p.red, p.base, 0.35), 700)
end

local armed_at = nil

--- Waits for the next jump F12 makes, then locks on to where it lands.
function M.arm_lockon()
  armed_at = vim.uv.now()
end

--- Locks on to the symbol under the cursor the franchise's way.
function M.lock_on()
  if not enabled() then
    return
  end
  local word = word_on_screen()
  if not word then
    return
  end
  local style = combat().lockon
  if style == "laser" then
    return lock_laser(word)
  end
  lock_reticle(word)
end

local function landed()
  if not armed_at or vim.bo.buftype ~= "" then
    return
  end
  local waited = vim.uv.now() - armed_at
  armed_at = nil
  if waited <= actions.ARM_MS then
    vim.schedule(M.lock_on)
  end
end

local function flash_line(buf, line, group, glyph, duration)
  local id = vim.api.nvim_buf_set_extmark(buf, ns, line, 0, {
    line_hl_group = group,
    virt_text = glyph and { { " " .. glyph, group .. "Glyph" } } or nil,
    virt_text_pos = "eol",
    priority = 205,
  })
  local base = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  require("yggdrasil.motion").fade_hl(group, { bg = base.bg }, { duration = duration })
  vim.defer_fn(function()
    pcall(vim.api.nvim_buf_del_extmark, buf, ns, id)
  end, duration + 120)
end

--- Flashes the cursor line with the parry glyph, when an edit there just cleared a diagnostic.
---@param buf integer the buffer the diagnostic left
function M.parry(buf)
  if not enabled() or buf ~= vim.api.nvim_get_current_buf() then
    return
  end
  local p = palette()
  vim.api.nvim_set_hl(0, "YggParry", { bg = blend(p.yellow, p.base, 0.4) })
  vim.api.nvim_set_hl(0, "YggParryGlyph", { fg = p.yellow, bold = true })
  flash_line(buf, vim.fn.line(".") - 1, "YggParry", combat().parry, actions.PARRY_MS)
end

--- Sweeps the lines an undo or redo changed, bottom up, with the rewind glyph on top.
---@param buf integer
---@param first integer first changed line, 1 based
---@param last integer
function M.rewind(buf, first, last)
  if not enabled() or not actions.big_undo(first, last) then
    return
  end
  local p = palette()
  vim.api.nvim_set_hl(0, "YggRewind", { bg = blend(p.blue or p.lavender, p.base, 0.3) })
  vim.api.nvim_set_hl(0, "YggRewindGlyph", { fg = p.blue or p.lavender, bold = true })
  local lit = {}
  local glyph_id = nil
  require("yggdrasil.motion").tween({
    duration = actions.REWIND_MS,
    easing = "linear",
    on_frame = function(_, raw)
      if not vim.api.nvim_buf_is_valid(buf) then
        return
      end
      local top = actions.rewound_to(first, last, raw)
      for line = top, last do
        if not lit[line] and line <= vim.api.nvim_buf_line_count(buf) then
          lit[line] = vim.api.nvim_buf_set_extmark(buf, ns, line - 1, 0, {
            line_hl_group = "YggRewind",
            priority = 204,
          })
        end
      end
    end,
    on_done = function()
      -- promised before anything here can fail, or the lines would stay lit for good
      vim.defer_fn(function()
        for _, id in pairs(lit) do
          pcall(vim.api.nvim_buf_del_extmark, buf, ns, id)
        end
        if glyph_id then
          pcall(vim.api.nvim_buf_del_extmark, buf, ns, glyph_id)
        end
      end, actions.REWIND_HOLD_MS)
      -- another undo within the sweep may have taken the line with it
      if vim.api.nvim_buf_is_valid(buf) and first <= vim.api.nvim_buf_line_count(buf) then
        glyph_id = vim.api.nvim_buf_set_extmark(buf, ns, first - 1, 0, {
          virt_text = { { " " .. combat().rewind, "YggRewindGlyph" } },
          virt_text_pos = "eol",
        })
      end
    end,
  })
end

-- the search highlight as the theme set it, the pulse always settles back on it
local search_rest = nil

local function remember_search()
  search_rest = vim.api.nvim_get_hl(0, { name = "CurSearch", link = false })
end

--- Makes the current search match glow and settle back.
function M.pulse()
  if not enabled() or not search_rest or not search_rest.bg then
    return
  end
  local p = palette()
  local bright = vim.tbl_extend("force", search_rest, { bg = blend(p.text, p.yellow, 0.35) })
  vim.api.nvim_set_hl(0, "CurSearch", bright)
  require("yggdrasil.motion").fade_hl("CurSearch", search_rest, { duration = actions.PULSE_MS })
end

--- Sends the world's currency flying from the cursor to the rune counter at the bottom right.
function M.coin()
  if not enabled() then
    return
  end
  local p = palette()
  vim.api.nvim_set_hl(0, "YggCoin", { fg = p.yellow, bg = p.base, bold = true })
  local pos = vim.fn.screenpos(0, vim.fn.line("."), vim.fn.col("."))
  local from = { row = math.max(0, pos.row - 1), col = math.max(0, pos.col - 1) }
  local to = { row = vim.o.lines - 2, col = vim.o.columns - 14 }
  local glyph = require("yggdrasil.franchise").current().currency.glyph
  local win = float(glyph, from.row, from.col, "YggCoin", 250)
  require("yggdrasil.motion").tween({
    duration = actions.COIN_MS,
    easing = "in_out_sine",
    on_frame = function(_, raw)
      if win and vim.api.nvim_win_is_valid(win) then
        local at = actions.coin_at(from, to, raw)
        pcall(vim.api.nvim_win_set_config, win, { relative = "editor", row = at.row, col = at.col })
      end
    end,
    on_done = function()
      close(win)
    end,
  })
end

local toast = nil

--- Slides an "obtained" toast in at the bottom left, in the franchise's words.
---@param item string what was won, like "PR #12"
function M.pickup(item)
  if vim.g.yggdrasil_combat == false then
    return
  end
  close(toast)
  local p = palette()
  vim.api.nvim_set_hl(0, "YggPickup", { fg = p.text, bg = p.mantle })
  local glyph = require("yggdrasil.franchise").current().currency.glyph
  local text = (" %s  %s "):format(
    glyph,
    require("yggdrasil.franchise").line("pickup.obtained", { item = item })
  )
  local bottom = vim.o.lines - 4
  toast = float(text, bottom, 1, "YggPickup", 110)
  local win = toast
  require("yggdrasil.motion").tween({
    duration = require("yggdrasil.motion").DURATIONS.quick,
    easing = "out_cubic",
    on_frame = function(t)
      if win and vim.api.nvim_win_is_valid(win) then
        pcall(vim.api.nvim_win_set_config, win, {
          relative = "editor",
          row = actions.toast_row(bottom, t),
          col = 1,
        })
      end
    end,
  })
  vim.defer_fn(function()
    if toast == win then
      close(win)
      toast = nil
    end
  end, actions.PICKUP_MS)
end

-- the undo tree before each change, per buffer, to tell an undo from typing
local trees = {}

local function undo_state()
  local tree = vim.fn.undotree()
  return { cur = tree.seq_cur, last = tree.seq_last }
end

local function on_change(args)
  local buf = args.buf
  if vim.bo[buf].buftype ~= "" or buf ~= vim.api.nvim_get_current_buf() then
    return
  end
  local before, after = trees[buf], undo_state()
  trees[buf] = after
  if actions.travelled(before, after) then
    M.rewind(buf, vim.fn.line("'["), vim.fn.line("']"))
  end
end

-- the match the cursor was last on, so moving inside it does not pulse again
local last_match = nil

local function on_move()
  if vim.v.hlsearch ~= 1 or vim.bo.buftype ~= "" then
    last_match = nil
    return
  end
  -- counting walks the whole buffer, so only a line with a match before the cursor pays for it
  local searched, start = pcall(vim.fn.searchpos, vim.fn.getreg("/"), "bcnW", vim.fn.line("."))
  if not searched or start[1] == 0 then
    return
  end
  local ok, count = pcall(vim.fn.searchcount, { recompute = true, maxcount = 999, timeout = 20 })
  if not ok or not count.current or count.current == 0 or count.exact_match == 0 then
    return
  end
  local spot = vim.fn.line(".") .. ":" .. vim.fn.col(".")
  if spot ~= last_match then
    last_match = spot
    M.pulse()
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_combat", { clear = true })
  remember_search()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = remember_search })
  vim.api.nvim_create_autocmd({ "BufEnter", "CursorMoved" }, { group = group, callback = landed })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(args)
      trees[args.buf] = vim.bo[args.buf].buftype == "" and undo_state() or nil
    end,
  })
  vim.api.nvim_create_autocmd("TextChanged", { group = group, callback = on_change })
  vim.api.nvim_create_autocmd("CursorMoved", { group = group, callback = on_move })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(args)
      trees[args.buf] = nil
    end,
  })
end

return M
