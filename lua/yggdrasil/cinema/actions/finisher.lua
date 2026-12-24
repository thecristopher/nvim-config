-- The finishing move a new PR lands on its branch's boss: the boss rises behind your page with every
-- crack your commits left, a last flurry opens more of them, the final blow breaks the glass with the
-- boss still in it (each world breaks it its own way, see moves/), and the PR's name lands in the light behind. Pure logic only, times are
-- milliseconds.
local battle = require("yggdrasil.cinema.actions.battle")
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")
local kit = require("yggdrasil.opening.actions.kit")

local M = {}

M.DURATION = 4700

M.TIMES = {
  enter = { from = 0, to = 350 },
  rise = { from = 150, to = 950 },
  kick = { from = 2050, to = 2200 },
  shatter = { from = 2420, to = 3700 },
  words = { from = 2620, to = 2840 },
  leave = { from = 4150, to = 4700 },
}

-- share of the scene after which only its own copy of the page shows
M.COVERED = M.TIMES.enter.to / M.DURATION

-- when the flurry before the last blow lands, faster and faster
local FLURRY = { 1080, 1250, 1390, 1510, 1610, 1700 }
-- what is left of the boss's health once every blow but the last one landed
local LAST_BREATH = 0.12

local function beat(name, elapsed, curve)
  return battle.beat(M.TIMES, name, elapsed, curve)
end

local function blows_for(move, health, columns, lines)
  local blows = {}
  for nth, at in ipairs(FLURRY) do
    blows[nth] = vim.tbl_extend("force", battle.spot(move, nth), {
      at = at,
      left = health * (1 - (1 - LAST_BREATH) * nth / #FLURRY),
      reach = 0.32 + 0.07 * nth,
      force = 1.6,
      size = 1,
    })
  end
  -- the last one reaches every corner
  local all = columns * 2.4 / lines
  blows[#blows + 1] = {
    at = M.TIMES.kick.to,
    x = 0,
    y = 45,
    side = 1,
    left = 0,
    reach = all,
    force = 4.5,
    size = 0,
    last = true,
    angle = battle.MOVES[move].cut,
  }
  return blows
end

--- Sets the stage of the end of a fight.
---@param opts { columns: integer, lines: integer, page: string[][], figure: Figure, target?: BattleTarget, move: string, health: number, scars: string[], seed: integer } scars is how hard each commit hit
---@return BattleScene
function M.plant(opts)
  return battle.plant({
    columns = opts.columns,
    lines = opts.lines,
    page = opts.page,
    figure = opts.figure,
    target = opts.target,
    move = opts.move,
    times = M.TIMES,
    health = opts.health,
    seed = opts.seed,
    scars = battle.scars(opts.move, opts.scars),
    blows = blows_for(opts.move, opts.health, opts.columns, opts.lines),
  })
end

local function tint(scene, elapsed)
  for _, blow in ipairs(scene.blows) do
    if blow.spell and elapsed >= blow.at - 90 and elapsed < blow.at + 90 then
      return blow.spell.color
    end
  end
end

local function draw_blows(scene, elapsed)
  local layer = canvas.new(scene.columns, scene.lines)
  for nth = 1, #FLURRY do
    scene.move.blow(layer, scene, scene.blows[nth], elapsed - scene.blows[nth].at)
  end
  local kick = M.TIMES.kick
  scene.move.final(layer, scene, elapsed - kick.to, kick.to - kick.from)
  return layer
end

-- the light behind the glass, once it is gone
local function backlight(scene, elapsed)
  local broken = beat("shatter", elapsed, "out_expo")
  local power = broken * (1 - 0.45 * beat("shatter", elapsed)) * (1 - beat("leave", elapsed))
  return power > 0 and scene.move.backlight(scene, power, elapsed) or nil
end

-- some moves take the light away before the last blow
local function dusk(scene, elapsed)
  local dark = scene.move.dusk
  if not dark or elapsed >= M.TIMES.kick.to then
    return 1
  end
  local from = FLURRY[#FLURRY] + 60
  local fallen = ease.progress(math.max(0, elapsed - from), M.TIMES.kick.from - from)
  return 1 - (1 - dark) * battle.stepped(fallen)
end

--- How white the screen burns right after the last blow, and as the glass gives way.
---@param scene BattleScene
---@param elapsed number
---@return number from 0 to 1
function M.flash(scene, elapsed)
  local flash, white = 0, scene.move.flash
  for _, burst in ipairs({
    { M.TIMES.kick.to, 170, white.kick },
    { M.TIMES.shatter.from, 160, white.shatter },
  }) do
    local age = elapsed - burst[1]
    if age >= 0 and age < burst[2] then
      flash = burst[3] * (1 - age / burst[2])
    end
  end
  return flash
end

--- The PR's words over the light.
---@param rows table[][]
---@param scene { columns: integer, lines: integer }
---@param elapsed number
---@param text { deed: string, title: string, caption: string }
---@param colors table<string, integer>
local function write_words(rows, scene, elapsed, text, colors)
  local landed = battle.stepped(beat("words", elapsed, "in_cubic"))
  local alpha = battle.stepped((0.4 + 0.6 * landed) * (1 - beat("leave", elapsed)))
  if landed == 0 or alpha == 0 then
    return
  end
  local fit = require("yggdrasil.ui.text").fit
  local room, middle = scene.columns - 8, math.floor(scene.lines / 2) + 1
  local title = fit(text.title, room)
  local wide = vim.fn.strdisplaywidth(title)
  local rule = ("─"):rep(math.floor(math.min(room, wide + 8) * landed / 2) * 2)
  local around =
    { column = scene.columns / 2, line = middle, wide = math.max(wide + 8, 44), tall = 4.2 }
  battle.hush(rows, around, 0.8 * alpha, colors.night)
  local bright = kit.mix(colors.light, 0xFFFFFF, 0.35)
  for _, line in ipairs({
    { middle - 3, fit(text.deed, room), bright, alpha },
    { middle - 1, rule, bright, alpha * 0.8 },
    { middle, battle.slam(title, landed, room), colors.title, alpha },
    { middle + 1, rule, bright, alpha * 0.8 },
    { middle + 3, fit(text.caption, room), colors.caption, alpha },
    { scene.lines, "press any key", colors.caption, alpha * 0.6 },
  }) do
    local col = math.floor((scene.columns - vim.fn.strdisplaywidth(line[2])) / 2)
    battle.write(rows[line[1]], col, line[2], line[3], line[4])
  end
end

--- The scene at a moment, a row of cells per line.
---@param scene BattleScene
---@param elapsed number
---@param colors table<string, integer>
---@param text { name: string, deed: string, title: string, caption: string }
---@return table[][] rows every cell as { glyph, front color, back color }
function M.compose(scene, elapsed, colors, text)
  local cells = battle.held(scene, elapsed, M.TIMES.kick.to)
  if elapsed >= M.TIMES.shatter.from then
    local seconds = (elapsed - M.TIMES.shatter.from) / 1000
    local left = 1 - beat("shatter", elapsed, "in_cubic")
    cells = scene.move.scatter(scene, cells, seconds, left)
  end
  local rows = battle.paint(scene, elapsed, cells, {
    sparks = draw_blows(scene, elapsed),
    tint = tint(scene, elapsed),
    flash = M.flash(scene, elapsed),
    dusk = dusk(scene, elapsed),
    behind = backlight(scene, elapsed),
  }, colors)
  -- the bar leaves with the glass
  local left = 1 - ease.progress(elapsed - M.TIMES.shatter.from, 260)
  local alpha = battle.stepped(beat("rise", elapsed) * left)
  battle.write_health(rows, scene, elapsed, text.name, colors, alpha)
  write_words(rows, scene, elapsed, text, colors)
  return rows
end

--- What the scene sounds like, in the order it plays.
---@return { at: number, sound: string }[]
function M.cues()
  return {
    { at = M.TIMES.rise.from, sound = "boss" },
    -- a sound needs a moment before it can play again
    { at = FLURRY[1], sound = "weapon" },
    { at = FLURRY[4], sound = "weapon" },
    { at = M.TIMES.kick.to, sound = "great" },
  }
end

return M
