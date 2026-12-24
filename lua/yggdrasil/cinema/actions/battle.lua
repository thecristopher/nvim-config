-- What every scene of a branch's fight shares: the boss behind the page, the blows that crack the
-- screen, the cracks earlier commits left, the health bar and the words. actions/strike.lua is the
-- blow of a commit and actions/finisher.lua the end of the fight. Pure logic only, times are
-- milliseconds.
local aim = require("yggdrasil.cinema.actions.aim")
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")
local figure = require("yggdrasil.cinema.actions.figure")
local glass = require("yggdrasil.cinema.actions.glass")
local kit = require("yggdrasil.opening.actions.kit")

local M = {}

M.FRAME_MS = 40

M.MOVES = require("yggdrasil.cinema.actions.moves")

-- a commit hits as hard as what it changed: how far it cracks the glass in shares of the screen's
-- lines, how far the screen jumps and how large the burst is
M.POWERS = {
  jab = { reach = 0.34, force = 1.2, size = 0.7 },
  hook = { reach = 0.5, force = 2.2, size = 1 },
  heavy = { reach = 0.72, force = 4, size = 1.45 },
}

-- steps of light, so a scene settles on a few hundred colors
local STEPS = 14
local DIM_PAGE = 0.3
-- share of the screen's lines the boss takes
local TALL = 0.9

---@class BattleBlow
---@field technique? string
---@field spell? { column: integer, name: string, color: integer }
---@field at number ms it lands
---@field x number units of the figure
---@field y number
---@field side integer -1 from the left, 1 from the right
---@field left number the boss's health once it landed
---@field reach number how far it cracks the glass, in shares of the screen's lines
---@field force number columns the screen jumps
---@field size number how large its burst is, 1 for a plain one
---@field angle? number
---@field last? boolean the one that ends the fight

---@alias BattleTarget { x: number, y: number, dx: number, dy: number }

---@class BattleScene
---@field columns integer
---@field lines integer
---@field page string[][] the glyphs that were on screen, by row
---@field figure Figure
---@field sprite? string
---@field layers? table
---@field times table<string, { from: number, to: number }> enter, rise and leave at least
---@field blows BattleBlow[]
---@field move BattleMove
---@field scars { x: number, y: number, reach: number, angle?: number }[] cracks from before, in units of the figure
---@field health number what the boss had left, from 0 to 1
---@field scale number dots per unit of the figure
---@field top number dots over its head
---@field target? BattleTarget
---@field heart { x: number, y: number } the middle of the boss, rows doubled
---@field glass Glass
---@field dim? number the light left on the page behind the boss
---@field frozen? table<integer, table> the pane as the last blow found it
---@field added? table[] a commit's lines on their way to the fist
---@field removed? table[] and the ones that fall as ash

---@param share number
---@return number the share in one of a few steps
function M.stepped(share)
  return math.floor(math.max(0, math.min(1, share)) * STEPS + 0.5) / STEPS
end

--- How far a beat has come, eased.
---@param times table<string, { from: number, to: number }>
---@param name string
---@param elapsed number
---@param curve? string in_out_sine by default
---@return number from 0 to 1
function M.beat(times, name, elapsed, curve)
  local span = times[name]
  return ease.ease(
    curve or "in_out_sine",
    ease.progress(math.max(0, elapsed - span.from), span.to - span.from)
  )
end

--- How much of the editor shows through the scene.
---@param times table<string, { from: number, to: number }>
---@param elapsed number
---@return integer winblend from 0 (covered) to 100 (gone)
function M.blend(times, elapsed)
  local shown = M.beat(times, "enter", elapsed) * (1 - M.beat(times, "leave", elapsed))
  return math.floor((1 - shown) * 100 + 0.5)
end

--- The spot a branch's nth commit hits.
---@param move string
---@param nth integer from 1
---@return { x: number, y: number, side: integer, angle?: number }
function M.spot(move, nth)
  local spots = M.MOVES[move].spots
  return spots[(nth - 1) % #spots + 1]
end

--- The cracks a branch's commits left, one for each.
---@param move string
---@param blows string[] how hard each one hit, keys of POWERS
---@return { x: number, y: number, reach: number, angle?: number }[]
function M.scars(move, blows)
  local out = {}
  for nth, power in ipairs(blows) do
    local spot = M.spot(move, nth)
    out[nth] = {
      x = spot.x,
      y = spot.y,
      angle = spot.angle,
      reach = (M.POWERS[power] or M.POWERS.hook).reach,
    }
  end
  return out
end

--- Recut only if the renderer changes, never once per frame.
function M.target(scene, target)
  scene.target = target
  local x, y = aim.on_boss(scene, 0, 45)
  scene.heart = { x = x, y = y }
  local hits
  if target and scene.move.cracks then
    hits = { scene.heart }
    for _, spot in ipairs(scene.move.spots) do
      local a, b = aim.on_boss(scene, spot.x, spot.y)
      hits[#hits + 1] = { x = a, y = b }
    end
  end
  scene.glass = glass.cut(scene.columns, scene.lines, scene.heart, scene.seed, hits)
end

--- Sets the stage, everything that never changes while the scene plays. The same seed always cuts
--- the same glass, so a branch keeps its cracks from one scene to the next.
---@param opts { columns: integer, lines: integer, page: string[][], figure: Figure, target?: BattleTarget, move: string, times: table, blows: BattleBlow[], scars: table[], health: number, seed: integer }
---@return BattleScene
function M.plant(opts)
  local scene = vim.tbl_extend("force", {}, opts)
  scene.move = M.MOVES[opts.move]
  scene.scale = opts.lines * 4 * TALL / 100
  scene.top = opts.lines * 4 * (1 - TALL)
  M.target(scene, opts.target)
  return scene
end

--- The boss's health at a moment, and how far the last blow's damage still shows.
---@param scene { health: number, blows: BattleBlow[] }
---@param elapsed number
---@return { fill: number, chip: number, since: number } since is ms from the last blow
function M.health(scene, elapsed)
  local fill, before, last = scene.health, scene.health, -math.huge
  for _, blow in ipairs(scene.blows) do
    if elapsed >= blow.at then
      before, fill, last = fill, blow.left, blow.at
    end
  end
  local drained = ease.ease("in_out_sine", ease.progress(elapsed - last - 160, 420))
  return { fill = fill, chip = fill + (before - fill) * (1 - drained), since = elapsed - last }
end

--- How far the screen jumps, in columns and rows, right after each blow.
---@param scene { blows: BattleBlow[] }
---@param elapsed number
---@return integer, integer
function M.shake(scene, elapsed)
  local force, since = 0, 0
  for _, blow in ipairs(scene.blows) do
    local age, lasts = elapsed - blow.at, 60 + blow.force * 80
    if age >= 0 and age < lasts then
      force, since = blow.force * (1 - age / lasts) * blow.side, age
    end
  end
  local x = force * math.cos(since / 22)
  return math.floor(x + 0.5), math.floor(math.abs(force) * 0.35 * math.sin(since / 17) + 0.5)
end

-- everything that cracked the glass so far
---@return BattleMark[]
local function impacts(scene, elapsed)
  local out = {}
  local risen = M.beat(scene.times, "rise", elapsed)
  local function add(mark, share)
    local x, y = aim.on_boss(scene, mark.x, mark.y)
    local reach = mark.reach * scene.lines * share
    out[#out + 1] = { x = x, y = y, reach = reach, angle = mark.angle, last = mark.last }
  end
  for _, scar in ipairs(risen > 0 and scene.scars or {}) do
    add(scar, risen)
  end
  for _, blow in ipairs(scene.blows) do
    if elapsed >= blow.at then
      add(blow, ease.ease("out_expo", (elapsed - blow.at) / 220))
    end
  end
  return out
end

-- the boss climbs into sight and leans away from every blow
local function pose(scene, elapsed)
  local risen = M.beat(scene.times, "rise", elapsed, "out_cubic")
  local lean = 0
  for _, blow in ipairs(scene.blows) do
    local age = elapsed - blow.at
    if age >= 0 and age < 260 then
      lean = -blow.side * 5 * math.min(1.6, blow.size) * (1 - age / 260)
    end
  end
  return {
    columns = scene.columns,
    lines = scene.lines,
    x = scene.columns + lean * scene.scale * 0.5,
    y = scene.top + (1 - risen) * scene.lines * 1.6,
    scale = scene.scale,
  },
    risen
end

local function draw_boss(scene, spot, elapsed, risen)
  if risen <= 0 then
    return {}
  end
  if scene.sprite then
    return require("yggdrasil.cinema.sprite").draw(scene.sprite, spot, elapsed)
  end
  return figure.draw(scene.figure, spot, elapsed)
end

-- the boss over the page, the glass still whole
local function pane(scene, elapsed)
  -- Ghostty draws the PNG below glyphs. Dark code would still print over the moon.
  if scene.layers and elapsed >= scene.times.rise.from then
    return {}
  end
  local spot, risen = pose(scene, elapsed)
  local boss = draw_boss(scene, spot, elapsed, risen)
  local dim, cells = 1 - (1 - (scene.dim or DIM_PAGE)) * risen, {}
  for line = 0, scene.lines - 1 do
    local page = scene.page[line + 1] or {}
    for column = 0, scene.columns - 1 do
      local cell, glyph = line * scene.columns + column, page[column + 1]
      local shape = boss[cell]
      if shape and scene.sprite then
        shape[3] = shape[3] * risen
        cells[cell] = shape
      elseif shape then
        cells[cell] = { canvas.GLYPHS[shape[1]], shape[2], shape[3] * risen, true }
      elseif glyph and glyph ~= " " then
        cells[cell] = { glyph, "page", dim }
      end
    end
  end
  return cells
end

-- the glass gives along its shards, near every blow
local function crack(scene, cells, marks, out)
  for cell, dots in pairs(scene.glass.cracks) do
    local x, y = cell % scene.columns, math.floor(cell / scene.columns) * 2
    local shown = glass.cracked(x, y, marks)
    if shown > 0.1 then
      local under = cells[cell]
      out[cell] = { canvas.GLYPHS[dots], "crack", 0.35 + 0.65 * shown, under and under[4] }
    end
  end
end

-- the mark each blow of the move leaves by itself
local function burn_in(scene, cells, marks, out)
  local layer = canvas.new(scene.columns, scene.lines)
  for _, mark in ipairs(marks) do
    scene.move.scar(layer, scene, mark)
  end
  for cell, dots in pairs(layer.mask) do
    local under = cells[cell]
    out[cell] = { canvas.GLYPHS[dots], "scar", layer.shade[cell], under and under[4] }
  end
end

--- Everything held in the glass: the page, the boss and the cracks over both.
---@param scene BattleScene
---@param elapsed number
---@param frozen_at? number the boss hangs still from here on
---@return table<integer, table> cells { glyph, tone, light, solid } by cell, counted from 0
function M.held(scene, elapsed, frozen_at)
  local frozen = frozen_at and elapsed >= frozen_at
  local cells = frozen and scene.frozen or pane(scene, elapsed)
  scene.frozen = frozen and cells or nil
  local marks = impacts(scene, elapsed)
  if #marks == 0 then
    return cells
  end
  local out = setmetatable({}, { __index = cells })
  if scene.move.cracks then
    crack(scene, cells, marks, out)
  end
  if scene.move.scar then
    burn_in(scene, cells, marks, out)
  end
  return out
end

---@class BattleLight
---@field tint? integer
---@field sparks OpeningCanvas what burns over everything: the blows
---@field flash number how white the screen is, from 0 to 1
---@field dusk? number the light left on what the glass holds, all of it by default
---@field behind? fun(column: integer, line: integer): number the light where no solid cell stands

local function ink(held, colors, back, gone)
  if not held then
    return " ", back, back
  end
  local tone, shade = held[2], M.stepped(held[3] * gone)
  if type(tone) == "table" then
    return held[1], kit.mix(back, tone[1] or back, shade), kit.mix(back, tone[2] or back, shade)
  end
  return held[1], kit.mix(back, colors[tone] or colors.page, shade), back
end

--- Colors a frame, a row of cells per line.
---@param scene BattleScene
---@param elapsed number
---@param cells table<integer, table> from held
---@param light BattleLight
---@param colors table<string, integer> the figure's tones plus night, page, crack, scar, light, behind and eye
---@return table[][] rows every cell as { glyph, front color, back color }
function M.paint(scene, elapsed, cells, light, colors)
  local jump_x, jump_y = M.shake(scene, elapsed)
  local flash = M.stepped(light.flash)
  local gone = (1 - M.beat(scene.times, "leave", elapsed)) * (light.dusk or 1)
  local burn = kit.mix(colors.light, 0xFFFFFF, 0.6)
  local rows = {}
  for line = 0, scene.lines - 1 do
    local row = {}
    for column = 0, scene.columns - 1 do
      local from, up = column - jump_x, line - jump_y
      local inside = from >= 0 and from < scene.columns and up >= 0 and up < scene.lines
      local held = inside and cells[up * scene.columns + from] or nil
      -- a shard keeps the dark of the room it broke from
      local lit = light.behind and not (held and held[4]) and light.behind(column, line) or 0
      local back = kit.mix(colors.night, colors.behind, M.stepped(lit))
      back = kit.mix(back, burn, flash)
      local glyph, front, background = ink(held, colors, back, gone)
      local source = line * scene.columns + column
      if scene.target then
        source = inside and up * scene.columns + from or -1
      end
      local spark = light.sparks.mask[source]
      if spark then
        glyph = canvas.GLYPHS[spark]
        front = kit.mix(back, light.tint or burn, M.stepped(light.sparks.shade[source]))
      end
      row[column + 1] = { glyph, front, background }
    end
    rows[line + 1] = row
  end
  return rows
end

--- Writes a run of glyphs over a row, on whatever stands behind them.
---@param row table[]|nil
---@param col integer cells from the left, 0 for the first
---@param text string
---@param front integer
---@param alpha number
function M.write(row, col, text, front, alpha)
  if not row then
    return
  end
  for index, glyph in ipairs(vim.fn.split(text, "\\zs")) do
    local cell = row[col + index]
    if cell then
      row[col + index] = { glyph, kit.mix(cell[3], front, alpha), cell[3] }
    end
  end
end

--- Dims the light around some words, softly so they never sit in a box.
---@param rows table[][]
---@param at { column: number, line: integer, wide: number, tall: number } rows and columns from 1
---@param share number how dark their middle gets
---@param night integer
function M.hush(rows, at, share, night)
  local reach = math.ceil(at.tall * 1.7)
  for line = math.max(1, at.line - reach), math.min(#rows, at.line + reach) do
    for column, cell in ipairs(rows[line]) do
      local dx, dy = (column - at.column) / (at.wide * 0.62), (line - at.line) / at.tall
      local dark = M.stepped(share * math.exp(-(dx * dx + dy * dy) ^ 2))
      if dark > 0 then
        rows[line][column] =
          { cell[1], kit.mix(cell[2], night, dark), kit.mix(cell[3], night, dark) }
      end
    end
  end
end

--- A line that lands spread wide and closes up as it hits.
---@param text string
---@param landed number from 0 to 1
---@param room integer cells it may take
---@return string
function M.slam(text, landed, room)
  local wide = vim.fn.strdisplaywidth(text)
  local gap = math.floor((1 - landed) * math.min(3, (room - wide) / math.max(1, wide)) + 0.5)
  return table.concat(vim.fn.split(text, "\\zs"), (" "):rep(math.max(0, gap)))
end

--- Writes the boss's name and health at the bottom of the scene.
---@param rows table[][]
---@param scene BattleScene
---@param elapsed number
---@param name string
---@param colors table<string, integer> title and night plus the bar's tones
---@param alpha number
function M.write_health(rows, scene, elapsed, name, colors, alpha)
  if alpha == 0 then
    return
  end
  local boss = require("yggdrasil.boss.actions")
  local risen, width = M.beat(scene.times, "rise", elapsed), boss.width(scene.columns)
  local health = M.health(scene, elapsed)
  local col, top = math.floor((scene.columns - width) / 2), scene.lines - 4
  for line = top - 1, top + 2 do
    for column = col - 1, col + width + 2 do
      local back = kit.mix(rows[line][column][3], colors.night, alpha)
      rows[line][column] = { " ", back, back }
    end
  end
  M.write(rows[top], col, require("yggdrasil.ui.text").fit(name, width), colors.title, alpha)
  for _, run in ipairs(boss.bar(width, health.fill * risen, health.chip * risen, health.since)) do
    M.write(rows[top + 1], col, run[1], colors[run[2]], alpha)
    col = col + vim.fn.strdisplaywidth(run[1])
  end
end

return M
