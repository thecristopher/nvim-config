-- The HUD's colors and how they move: its highlights, the transitions that fade to rest and each
-- world's ambient life (grace along the Roundtable's rules, the inventory's CRT). Everything runs on yggdrasil/motion's clock, so <leader>um, an expedition and a macro still it.
local actions = require("yggdrasil.hud.actions")
local ambient = require("yggdrasil.hud.actions.ambient")
local world = require("yggdrasil.hud.world")

local M = {}

-- the CRT's scanlines and its refresh bar, apart so a frame only moves the bar
local scan_ns = vim.api.nvim_create_namespace("yggdrasil_hud_scan")
local roll_ns = vim.api.nvim_create_namespace("yggdrasil_hud_roll")

local function rest_looks()
  local p, blend = world.palette_and_blend()
  return actions.hud_groups(p, blend, world.style() == "inventory")
end

--- Sets every HUD highlight group to its resting look.
function M.define_highlights()
  for name, look in pairs(rest_looks()) do
    vim.api.nvim_set_hl(0, name, look)
  end
  local p = world.palette_and_blend()
  vim.api.nvim_set_hl(0, "YggHudNight", { fg = p.text, bg = p.base })
end

local function fade_to_rest(from, duration)
  local rest = rest_looks()
  local motion = require("yggdrasil.motion")
  for name, look in pairs(from) do
    vim.api.nvim_set_hl(0, name, look)
    motion.fade_hl(name, rest[name], { duration = duration })
  end
end

--- The slot the cursor lands on glows and settles.
function M.pulse_selection(atlas)
  if not require("yggdrasil.motion").enabled() then
    return
  end
  if atlas then
    local p, blend = world.palette_and_blend()
    return fade_to_rest({ YggHudSlotSel = { bg = blend(p.rosewater, p.base, 0.26) } }, 100)
  end
  local p, blend = world.palette_and_blend()
  fade_to_rest(actions.selection_flash(p, blend), require("yggdrasil.motion").DURATIONS.quick)
end

--- Light the chosen category and let it settle on the shared motion clock.
function M.pulse_filter()
  if require("yggdrasil.motion").enabled() then
    local p = world.palette_and_blend()
    fade_to_rest({ YggHudFilterSel = { fg = p.base, bg = p.rosewater, bold = true } }, 180)
    M.pulse_selection(true)
  end
end

--- A new tab flashes its plate or rule as the selection lands in it.
function M.pulse_tab(atlas)
  if not require("yggdrasil.motion").enabled() then
    return
  end
  if atlas then
    local p = world.palette_and_blend()
    return fade_to_rest({ YggHudActive = { fg = p.base, bg = p.rosewater, bold = true } }, 150)
  end
  local p, blend = world.palette_and_blend()
  local flash = actions.selection_flash(p, blend)
  flash.YggHudTabSel = world.style() == "inventory" and { fg = p.base, bg = p.text, bold = true }
    or { fg = p.text, bold = true }
  flash.YggHudRuleSel = { fg = p.text }
  flash.YggHudPill = { fg = p.base, bg = p.text, bold = true }
  flash.YggHudPillEdge = { fg = p.text }
  fade_to_rest(flash, 260)
end

local cascading
-- how long the words take to come out of the night under the tree
local RISE_MS = 700

function M.stop_entrance()
  if cascading then
    cascading:stop()
    cascading = nil
  end
end

-- Animate five shared highlights. Text, cursor and images stay in place throughout.
local function marquee(current, shown, p, blend)
  local motion = require("yggdrasil.motion")
  local rest = rest_looks()
  cascading = motion.tween({
    duration = 320,
    frame_ms = 24,
    easing = "linear",
    on_frame = function(_, raw)
      if current() ~= shown or not shown.atlas then
        return
      end
      local t = motion.enabled() and raw or 1
      for d = 0, 4 do
        local name = "YggHudMarquee" .. d
        local amount = ambient.marquee(t, d)
        local fg = blend(rest[name].fg, p.base, 0.18 + 0.82 * amount)
        vim.api.nvim_set_hl(0, name, { fg = fg, bold = true })
      end
    end,
  })
end

--- The whole HUD rises out of the background when it opens, unveiling itself row by row from the
--- top while its colors fade in.
---@param current fun(): table the HUD's state right now, a new one or nil once it closed
---@param refresh fun() redraws the HUD
function M.entrance(current, refresh)
  M.stop_entrance()
  if not require("yggdrasil.motion").enabled() then
    return
  end
  local p, blend = world.palette_and_blend()
  local shown = current()
  if shown.night then
    -- the tree grows over it, so the words only have to come out of the dark
    return fade_to_rest(actions.sunk(rest_looks(), p.base, blend, 0.1), RISE_MS)
  end
  if shown.atlas then
    return marquee(current, shown, p, blend)
  end
  fade_to_rest(
    actions.sunk(rest_looks(), p.base, blend, 0.15),
    require("yggdrasil.motion").DURATIONS.settle
  )
  local rows = vim.api.nvim_win_get_height(shown.win)
  cascading = require("yggdrasil.motion").tween({
    duration = actions.CASCADE_MS,
    easing = "out_cubic",
    frame_ms = 32,
    on_frame = function(eased, raw)
      if current() ~= shown then
        return
      end
      local front = raw < 1 and math.floor(eased * rows) or nil
      if front == shown.cascade then
        return
      end
      shown.cascade = front
      refresh()
    end,
  })
end

-- the CRT sits under the cards and panels. Its scanlines need a solid body: on a see through one
-- (opacity or a backdrop) they would be opaque stripes over the terminal's own background
local function scanlines_wanted()
  return world.style() == "inventory" and vim.api.nvim_get_hl(0, { name = "Normal" }).bg ~= nil
end

--- Lays the CRT's scanlines over the HUD's buffer, in the worlds that have them.
---@param state table
function M.draw_scanlines(state)
  vim.api.nvim_buf_clear_namespace(state.buf, scan_ns, 0, -1)
  if not scanlines_wanted() then
    return
  end
  for row = 0, vim.api.nvim_buf_line_count(state.buf) - 1 do
    if ambient.scanline(row) then
      vim.api.nvim_buf_set_extmark(
        state.buf,
        scan_ns,
        row,
        0,
        { line_hl_group = "YggHudScan", priority = 10 }
      )
    end
  end
end

local function draw_roll(state, elapsed)
  vim.api.nvim_buf_clear_namespace(state.buf, roll_ns, 0, -1)
  local row = ambient.roll_row(elapsed, vim.api.nvim_buf_line_count(state.buf))
  if row then
    vim.api.nvim_buf_set_extmark(
      state.buf,
      roll_ns,
      row,
      0,
      { line_hl_group = "YggHudRoll", priority = 20 }
    )
  end
end

-- the looks this world's life wears at this moment
local function ambient_looks(elapsed)
  local p, blend = world.palette_and_blend()
  local style = world.style()
  if style == "roundtable" then
    return ambient.grace_looks(p, blend, elapsed)
  elseif style == "inventory" then
    return { YggHudLamp = ambient.lamp_look(p, blend, ambient.lamp_dark(elapsed)) }
  end
  return {}
end

-- only the groups that changed since the last frame are set again, so a resting frame costs nothing
local worn = {}
local function ambient_frame(state, elapsed)
  for name, look in pairs(ambient_looks(elapsed)) do
    if not vim.deep_equal(worn[name], look) then
      worn[name] = look
      vim.api.nvim_set_hl(0, name, look)
    end
  end
  if world.style() == "inventory" then
    draw_roll(state, elapsed)
  end
end

--- Starts the world's ambient life over the HUD, until the HUD it started on closes.
---@param current fun(): table the HUD's state right now, a new one or nil once it closed
---@return table loop the yggdrasil/motion loop, stopped when the HUD closes
function M.start_ambient(current)
  local shown = current()
  worn = {}
  return require("yggdrasil.motion").loop({
    interval = ambient.FRAME_MS,
    on_tick = function(elapsed)
      if current() ~= shown or not vim.api.nvim_buf_is_valid(shown.buf) then
        return false
      end
      -- the entrance owns the colors until it settles, and a hidden HUD skips its frames
      if elapsed < ambient.SETTLE_MS or vim.fn.bufwinid(shown.buf) == -1 then
        return
      end
      ambient_frame(shown, elapsed - ambient.SETTLE_MS)
    end,
  })
end

return M
