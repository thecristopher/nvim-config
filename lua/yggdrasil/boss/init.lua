-- A boss health bar for the fights other modules stage: a new branch, merge conflicts, the last
-- level of a drill. Every step they count lands as a hit with a gold chip of damage, and the last
-- one fells the boss. Worlds where the boss is a stalker draw a hall instead, with the boss walking
-- toward you, and worlds where it steals the scene draw a row of broken hearts that every hit mends.
local actions = require("yggdrasil.boss.actions")
local motion = require("yggdrasil.motion")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_boss")
local fights = {}
-- what each buffer's fight was staged with, the count belongs to the module that staged it
local stages = {}
local view
local animation
local hunt

-- steps a freshly mended heart glows through on its way back to plain pink
local GLOW_LEVELS = 4

local function palette()
  return require("yggdrasil.themes").palette()
end

local function define_highlights()
  local p = palette()
  -- the space around the text stays see through, only the bar and its letters are drawn
  local clear = { bg = p.base, blend = 100 }
  vim.api.nvim_set_hl(0, "YggBossVeil", clear)
  vim.api.nvim_set_hl(0, "YggBossName", vim.tbl_extend("force", clear, { fg = p.text }))
  vim.api.nvim_set_hl(
    0,
    "YggBossDamage",
    vim.tbl_extend("force", clear, { fg = p.subtext1, bold = true })
  )
  vim.api.nvim_set_hl(0, "YggBossFill", vim.tbl_extend("force", clear, { fg = p.red }))
  vim.api.nvim_set_hl(0, "YggBossChip", vim.tbl_extend("force", clear, { fg = p.yellow }))
  vim.api.nvim_set_hl(0, "YggBossEmpty", vim.tbl_extend("force", clear, { fg = p.surface2 }))
  -- the scene's hearts: broken ones gray, mended ones in her pink, fresh ones glowing toward light
  vim.api.nvim_set_hl(0, "YggBossBroken", vim.tbl_extend("force", clear, { fg = p.overlay1 }))
  vim.api.nvim_set_hl(0, "YggBossMended", vim.tbl_extend("force", clear, { fg = p.pink }))
  local blend = require("yggdrasil.themes.actions").blend
  for level = 1, GLOW_LEVELS do
    local glow = blend(blend(p.yellow, "#FFFFFF", 0.7), p.pink, level / GLOW_LEVELS)
    vim.api.nvim_set_hl(
      0,
      "YggBossFresh" .. level,
      vim.tbl_extend("force", clear, { fg = glow, bold = true })
    )
  end
end

local function stalker_mode()
  return require("yggdrasil.franchise").mechanic("boss") == "stalker"
end

local function scene_mode()
  return require("yggdrasil.franchise").mechanic("boss") == "scene"
end

local function enabled()
  return vim.g.yggdrasil_boss ~= false
end

-- with motion stilled every animation is already over, so the bar shows its final state
local function now()
  return motion.enabled() and vim.uv.now() or math.huge
end

local function row_for_cursor()
  return actions.placement({
    lines = vim.o.lines,
    cmdheight = vim.o.cmdheight,
    statusline = vim.o.laststatus > 0 and 1 or 0,
    cursor_row = vim.fn.screenrow(),
    top = 1,
  })
end

local function close_view()
  if not view then
    return
  end
  pcall(vim.api.nvim_win_close, view.win, true)
  pcall(vim.api.nvim_buf_delete, view.buf, { force = true })
  view = nil
end

-- stops the animation too, or its next frame would draw the bar again over another buffer
local function hide()
  if animation then
    animation:stop()
  end
  if hunt then
    hunt:stop()
  end
  animation, hunt = nil, nil
  close_view()
end

local function window_config(width)
  return {
    relative = "editor",
    row = row_for_cursor(),
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = actions.HEIGHT,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 40,
    noautocmd = true,
  }
end

local function open_view()
  local width = actions.width(vim.o.columns)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local win = vim.api.nvim_open_win(buf, false, window_config(width))
  -- any winblend switches on per cell blending, the groups then decide what shows through
  vim.wo[win].winblend = 1
  vim.wo[win].winhighlight = "Normal:YggBossVeil"
  view = { buf = buf, win = win, width = width }
end

local function bar_line(segments)
  local runs = {
    { segments.fill, "YggBossFill" },
    { segments.chip, "YggBossChip" },
    { segments.empty, "YggBossEmpty" },
  }
  local text, marks, byte = "", {}, 0
  for _, run in ipairs(runs) do
    local piece = ("━"):rep(run[1])
    table.insert(marks, { byte, byte + #piece, run[2] })
    text, byte = text .. piece, byte + #piece
  end
  return text, marks
end

local function hall_line(hall)
  local runs = {
    { "●", "YggBossChip" },
    { ("┈"):rep(hall.near), "YggBossFill" },
    { "◆", "YggBossFill" },
    { ("┈"):rep(hall.far), "YggBossEmpty" },
  }
  local text, marks = "", {}
  for _, run in ipairs(runs) do
    table.insert(marks, { #text, #text + #run[1], run[2] })
    text = text .. run[1]
  end
  return text, marks
end

local HEART_GROUPS = { broken = "YggBossBroken", mended = "YggBossMended" }

-- the hearts mended by the last hits, scaled when one heart stands for several
local function fresh_hearts(fight, hearts, glow)
  if glow <= 0 then
    return 0
  end
  return math.min(hearts.mended, math.ceil((fight.damage or 0) * hearts.total / fight.peak))
end

local function heart_line(fight, width)
  local moment = now()
  local hearts = actions.hearts(fight.left, fight.peak, width)
  local glow = actions.mend_glow(fight.hit_at and moment - fight.hit_at or nil)
  local shown = actions.hearts_shown(hearts.total, moment - fight.entered_at)
  local row = actions.heart_row(hearts, fresh_hearts(fight, hearts, glow), shown)
  local fresh_group = "YggBossFresh" .. math.max(1, math.ceil(glow * GLOW_LEVELS))
  local text = (" "):rep(math.max(0, math.floor((width - hearts.total * actions.HEART_CELLS) / 2)))
  local marks = {}
  for _, heart in ipairs(row) do
    local piece = heart.glyph .. " "
    table.insert(marks, { #text, #text + #heart.glyph, HEART_GROUPS[heart.state] or fresh_group })
    text = text .. piece
  end
  return text, marks
end

local function paint(header, name_end, line, marks)
  vim.api.nvim_buf_set_lines(view.buf, 0, -1, false, { header, line })
  vim.api.nvim_buf_clear_namespace(view.buf, ns, 0, -1)
  vim.api.nvim_buf_set_extmark(view.buf, ns, 0, 0, { end_col = name_end, hl_group = "YggBossName" })
  vim.api.nvim_buf_set_extmark(
    view.buf,
    ns,
    0,
    name_end,
    { end_col = #header, hl_group = "YggBossDamage" }
  )
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(
      view.buf,
      ns,
      1,
      mark[1],
      { end_col = mark[2], hl_group = mark[3] }
    )
  end
end

-- the stalker keeps walking between fixes, so the hall redraws on its own while the hunt is on
local function render_stalker(fight)
  local closeness = actions.closeness(fight.left, fight.peak, now() - fight.entered_at)
  local line, marks = hall_line(actions.hall(view.width, closeness))
  paint(actions.stalker_header(fight.name, closeness, view.width), #fight.name, line, marks)
  if hunt and hunt:running() then
    return
  end
  hunt = motion.loop({
    interval = 250,
    on_tick = function()
      if not view or animation and animation:running() then
        return
      end
      local current = fights[vim.api.nvim_get_current_buf()]
      if current then
        render_stalker(current)
      end
    end,
  })
end

local function render(fight)
  if not view or not vim.api.nvim_win_is_valid(view.win) then
    open_view()
  end
  if stalker_mode() then
    return render_stalker(fight)
  end
  if scene_mode() then
    local line, marks = heart_line(fight, view.width)
    local header = actions.scene_header(fight.name, fight.health, view.width)
    return paint(header, #fight.name, line, marks)
  end
  local frame = actions.frame(fight, now())
  local header = actions.header(fight.name, frame.damage, view.width)
  local bar, marks = bar_line(actions.segments(view.width, frame.fill, frame.chip))
  paint(header, #fight.name, bar, marks)
end

local function animate(fight, duration, on_done)
  if animation then
    animation:stop()
  end
  animation = motion.tween({
    duration = duration,
    easing = "linear",
    frame_ms = 33,
    on_frame = function()
      render(fight)
    end,
    on_done = on_done,
  })
end

-- the voice belongs to whoever staged the fight, like btb's coach, so the boss only brings the banner
local function felled(buf, fight)
  fights[buf] = nil
  local stage = stages[buf]
  stages[buf] = nil
  hide()
  if not stage or stage.banner == false then
    return
  end
  require("yggdrasil.banner").show(stage.banner or "felled", { subtitle = fight.name })
end

-- a fleeting fight walks off once its hit settles, and comes back at the next one
local function leave_later(buf, fight)
  vim.defer_fn(function()
    if fights[buf] == fight then
      M.stage(buf, nil)
    end
  end, actions.LINGER_MS)
end

local function engage(fight, stage)
  fight.engaged = true
  fight.peak = math.max(fight.left, stage.peak or 0)
  fight.health = actions.health(fight.left, fight.peak)
  fight.entered_at = vim.uv.now()
  fight.name = stage.name
  -- a fleeting fight coming back for its next hit is already known, only its first entrance roars
  if not stage.quiet then
    require("yggdrasil.sound").play("boss")
  end
  animate(fight, actions.ENTRANCE_MS)
end

-- every step counted is a hit: the health drops at once and the gold chip drains behind it
local function hit(buf, fight, left)
  local landed = fight.left - left
  local fresh = fight.hit_at and vim.uv.now() - fight.hit_at < actions.hit_duration()
  fight.chip_from = fresh
      and actions.chip_at(fight.chip_from, fight.health, vim.uv.now() - fight.hit_at)
    or fight.health
  fight.damage = (fresh and fight.damage or 0) + landed
  fight.hit_at = vim.uv.now()
  fight.left = left
  fight.health = actions.health(left, fight.peak)
  local on_done
  if left == 0 then
    on_done = function()
      felled(buf, fight)
    end
  elseif stages[buf] and stages[buf].fleeting then
    on_done = function()
      leave_later(buf, fight)
    end
  end
  animate(fight, actions.hit_duration(), on_done)
end

-- a count that climbs heals the boss, and a worse moment than before raises its full health
local function heal(fight, left)
  fight.left = left
  fight.peak = math.max(fight.peak, left)
  fight.health = actions.health(left, fight.peak)
  fight.hit_at = nil
  render(fight)
end

local function update_engaged(buf, fight, left)
  if left < fight.left then
    return hit(buf, fight, left)
  end
  if left > fight.left then
    return heal(fight, left)
  end
  render(fight)
end

-- a staged fight starts at once, its module already decided it is worth one
local function refresh_stage(buf, stage)
  local fight = fights[buf]
  if fight and fight.engaged then
    fight.name = stage.name
    return update_engaged(buf, fight, stage.count)
  end
  hide()
  if stage.count <= 0 then
    stages[buf] = nil
    return
  end
  fight = { left = stage.count }
  fights[buf] = fight
  engage(fight, stage)
end

--- Reconciles the bar with the fight staged on the current buffer: starts, updates, hides or ends it.
function M.refresh()
  local buf = vim.api.nvim_get_current_buf()
  if not enabled() or vim.bo[buf].buftype ~= "" or not stages[buf] then
    return hide()
  end
  refresh_stage(buf, stages[buf])
end

--- Stages a fight on a buffer that another module counts: every count that drops lands a hit, and
--- reaching zero fells the boss.
---@param buf integer
---@param stage { name: string, count: integer, peak?: integer, banner?: string|false, quiet?: boolean, fleeting?: boolean }|nil nil ends it quietly
function M.stage(buf, stage)
  if not stage then
    if stages[buf] then
      stages[buf], fights[buf] = nil, nil
      if buf == vim.api.nvim_get_current_buf() then
        hide()
      end
    end
    return
  end
  stages[buf] = stage
  if buf == vim.api.nvim_get_current_buf() then
    M.refresh()
  end
end

--- Plays one moment of a fight that lives outside any buffer, like a branch's: the boss walks on
--- at `from`, takes a hit down to `to`, and walks off again unless that hit fells it.
---@param buf integer the buffer to show it over
---@param moment { name: string, from: integer, to: integer, peak: integer, banner?: string|false }
function M.moment(buf, moment)
  local stage = {
    name = moment.name,
    count = moment.from,
    peak = moment.peak,
    banner = moment.banner,
    quiet = moment.from < moment.peak,
    fleeting = true,
  }
  M.stage(buf, stage)
  if not M.engaged(buf) then
    return
  end
  if moment.to >= moment.from then
    return leave_later(buf, fights[buf])
  end
  vim.defer_fn(function()
    if stages[buf] == stage then
      stage.count = moment.to
      M.stage(buf, stage)
    end
  end, actions.ENTRANCE_MS)
end

--- Returns the boss guarding this week's region, carrying the cycle past the first year like a second journey.
---@return string
function M.region_boss()
  -- a region with a week's ladder sends today's rung, the others their one boss
  local name = require("yggdrasil.ladder").boss()
    or actions.boss_for(require("yggdrasil.themes").current().name)
  local ok, label = pcall(function()
    return require("yggdrasil.feats").cycle_label()
  end)
  return (ok and label) and ("%s, %s"):format(name, label) or name
end

--- Tells whether a boss is fighting in a buffer, so other celebrations can step aside.
---@param buf integer
---@return boolean
function M.engaged(buf)
  return fights[buf] ~= nil and fights[buf].engaged == true
end

--- Flips boss fights on or off.
function M.toggle()
  vim.g.yggdrasil_boss = not enabled()
  M.refresh()
  vim.notify("Boss fights " .. (enabled() and "on" or "off"))
end

local function follow_cursor()
  if not view or not vim.api.nvim_win_is_valid(view.win) then
    return
  end
  local row = row_for_cursor()
  if vim.api.nvim_win_get_config(view.win).row ~= row then
    vim.api.nvim_win_set_config(
      view.win,
      { relative = "editor", row = row, col = window_config(view.width).col }
    )
  end
end

function M.setup()
  define_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_boss", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = define_highlights })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function()
      vim.schedule(M.refresh)
    end,
  })
  vim.api.nvim_create_autocmd("BufDelete", {
    group = group,
    callback = function(ev)
      fights[ev.buf], stages[ev.buf] = nil, nil
    end,
  })
  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      hide()
      M.refresh()
    end,
  })
  vim.api.nvim_create_autocmd(
    { "CursorMoved", "CursorMovedI", "WinScrolled" },
    { group = group, callback = follow_cursor }
  )
  vim.api.nvim_create_user_command("Boss", M.toggle, { desc = "Toggle Yggdrasil boss fights" })
end

return M
