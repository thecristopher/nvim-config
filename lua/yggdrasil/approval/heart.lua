-- The heart in the statusline that opens her approval with a click. When you gain some it beats and the
-- character's own glyphs (`skin.approval.flies`) fly out of it, and it keeps how much it was beside it
-- until you look, letting a few more go now and then. When you lose some it breaks, and nothing flies.
-- The flight takes no focus, lets clicks through and never interrupts a transition: it waits until the
-- screen has been calm for a moment, and leaves to come back later if one begins halfway.
-- `vim.g.yggdrasil_hearts = false` keeps the heart still, and so do a focus block and stilled motion.
local actions = require("yggdrasil.approval.actions.heart")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_approval_heart")
local WAIT_MS = 300
-- one scene often brings the next (a cutscene, then its banner), so one clear look is not enough
local CALM_LOOKS = 4
local TICK_MS = 40
-- how long it waits to call again, how many times, and with how many glyphs
local CALL_MS, CALLS, CALL_GLYPHS = 20000, 3, 3
local SHADES = 4

-- what changed since you last looked at her approval, by the character it happened with
---@type { character: string, gained: integer }|nil
local unseen
---@type { win: integer|nil, loop: table|nil, began: integer|nil }
local flight = { win = nil, loop = nil, began = nil }
-- each change makes the waits of the one before it stale
local turn = 0

local function character()
  return require("yggdrasil.themes").current().character
end

local function gained()
  return unseen and unseen.character == character() and unseen.gained or 0
end

local function refresh()
  require("yggdrasil.utils").refresh_statusline()
end

local function may_fly()
  return vim.g.yggdrasil_hearts ~= false
    and require("yggdrasil.motion").enabled()
    and #vim.api.nvim_list_uis() > 0
    and require("yggdrasil.expedition").hub_item() == nil
end

--- The heart for the statusline, empty when the week's character keeps no count.
---@return string
function M.statusline()
  local approval = require("yggdrasil.approval")
  local stage = approval.stage()
  return stage and actions.label(stage, gained(), approval.waiting()) or ""
end

--- The heart's color: her stage's, quiet until something changed, and beating while glyphs fly.
---@return table lualine color
function M.color()
  local palette = require("yggdrasil.themes").palette()
  local approval = require("yggdrasil.approval")
  local color = palette[actions.color(approval.stage() or "guarded", gained())]
  local blend = require("yggdrasil.themes.actions").blend
  if gained() == 0 and not approval.waiting() then
    return { fg = blend(color, palette.surface0, 0.6) }
  end
  local dimmed = flight.began and not actions.beating(vim.uv.now() - flight.began)
  return { fg = dimmed and blend(color, palette.surface0, 0.6) or color, gui = "bold" }
end

local function in_transition()
  local burning = package.loaded["yggdrasil.cinema.transition"]
  if
    require("yggdrasil.signpost").traveling()
    or require("yggdrasil.opening").playing()
    or (burning and burning.playing())
  then
    return true
  end
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local config = vim.api.nvim_win_get_config(win)
    -- the weather lies under everything at zindex 1 and hides nothing
    local over = config.relative ~= "" and not config.hide and (config.zindex or 50) > 1
    if over and actions.covers(config, vim.o.columns, vim.o.lines) then
      return true
    end
  end
  return false
end

-- where the heart is drawn right now, nil when the bar has no room for it
local function heart_column()
  local label = M.statusline()
  if label == "" or vim.o.laststatus == 0 then
    return nil
  end
  local ok, drawn = pcall(vim.api.nvim_eval_statusline, vim.o.statusline, {
    winid = vim.api.nvim_get_current_win(),
    maxwidth = vim.o.columns,
  })
  return ok and actions.column(drawn.str, label) or nil
end

local function land()
  if flight.loop then
    flight.loop:stop()
  end
  if flight.win then
    pcall(vim.api.nvim_win_close, flight.win, true)
  end
  flight = { win = nil, loop = nil, began = nil }
  refresh()
end

local function define_highlights()
  local palette = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  local stage = require("yggdrasil.approval").stage() or "guarded"
  local colors = { palette[actions.color(stage, 1)], palette.pink, palette.yellow }
  for tone, color in ipairs(colors) do
    for shade = 1, SHADES do
      vim.api.nvim_set_hl(0, ("YggHeartFly%d%d"):format(tone, shade), {
        fg = blend(color, palette.base, shade / SHADES),
        bg = palette.base,
        blend = 0,
      })
    end
  end
  vim.api.nvim_set_hl(0, "YggHeartAir", { bg = palette.base, blend = 100 })
  return #colors
end

-- the empty air over the heart its glyphs fly through
local function open_air(column)
  local width = math.min(actions.WIDTH, vim.o.columns)
  local bottom = vim.o.lines - vim.o.cmdheight - 1
  local height = math.min(actions.HEIGHT, bottom)
  local left = math.min(math.max(0, column - math.floor(width / 2)), vim.o.columns - width)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ "" }, height))
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = bottom - height,
    col = left,
    width = width,
    height = height,
    style = "minimal",
    border = "none",
    focusable = false,
    mouse = false,
    zindex = 230,
    noautocmd = true,
  })
  vim.wo[win].winblend = 100
  vim.wo[win].winhighlight = "Normal:YggHeartAir"
  return { win = win, buf = buf, origin = column - left, width = width, height = height }
end

local function paint(air, count, elapsed, glyphs, tones)
  vim.api.nvim_buf_clear_namespace(air.buf, ns, 0, -1)
  for _, one in ipairs(actions.flight(count, elapsed, air)) do
    local shade = math.max(1, math.ceil(one.strength * SHADES))
    local group = ("YggHeartFly%d%d"):format((one.kind - 1) % tones + 1, shade)
    vim.api.nvim_buf_set_extmark(air.buf, ns, one.row, 0, {
      virt_text = { { glyphs[(one.kind - 1) % #glyphs + 1], group } },
      virt_text_win_col = one.col,
    })
  end
end

local function fly(count, on_interrupted)
  local column = heart_column()
  if not column then
    return
  end
  land()
  local tones = define_highlights()
  local glyphs = require("yggdrasil.skin").current().approval.flies
  local air = open_air(column)
  local lasts, bright = actions.duration(count), nil
  local mine = { win = air.win, began = vim.uv.now() }
  flight = mine
  mine.loop = require("yggdrasil.motion").loop({
    interval = TICK_MS,
    from_start = true,
    on_tick = function(elapsed)
      if flight ~= mine then
        return false
      end
      if in_transition() then
        land()
        on_interrupted()
        return false
      end
      if elapsed >= lasts or not vim.api.nvim_win_is_valid(air.win) then
        land()
        return false
      end
      paint(air, count, elapsed, glyphs, tones)
      if actions.beating(elapsed) ~= bright then
        bright = actions.beating(elapsed)
        refresh()
      end
    end,
  })
end

-- flies once the screen has been calm for a few looks in a row, then calls a few more times while you
-- have not looked. One that a transition cut short waits for its turn again
local function call(count, calls_left, mine, calm)
  if mine ~= turn or gained() <= 0 or not may_fly() then
    return
  end
  calm = in_transition() and 0 or (calm or 0) + 1
  if calm < CALM_LOOKS then
    vim.defer_fn(function()
      call(count, calls_left, mine, calm)
    end, WAIT_MS)
    return
  end
  local interrupted = false
  fly(count, function()
    interrupted = true
    call(count, calls_left, mine)
  end)
  if calls_left > 0 then
    vim.defer_fn(function()
      if not interrupted then
        call(CALL_GLYPHS, calls_left - 1, mine)
      end
    end, CALL_MS)
  end
end

--- Shows a change of her approval on the heart, added to what you have not looked at yet.
---@param change integer
function M.pop(change)
  if change == 0 then
    return
  end
  unseen = { character = character(), gained = gained() + change }
  turn = turn + 1
  refresh()
  if change < 0 then
    return land()
  end
  call(actions.count(gained()), CALLS, turn)
end

--- Settles the heart once you looked at her approval.
function M.seen()
  unseen = nil
  turn = turn + 1
  land()
end

return M
