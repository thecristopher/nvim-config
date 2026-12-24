-- The blow a commit lands on its branch's boss: the lines it adds leave the page and gather in
-- the fist (or whatever the world fights with, see moves/), the ones it takes away crumble to ash, and all of it hits the boss once, as hard as the diff
-- is large. The crack stays for the next commit. Pure logic only, times are milliseconds.
local aim = require("yggdrasil.cinema.actions.aim")
local battle = require("yggdrasil.cinema.actions.battle")
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")
local kit = require("yggdrasil.opening.actions.kit")

local M = {}

M.DURATION = 2150

M.TIMES = {
  enter = { from = 0, to = 140 },
  rise = { from = 60, to = 460 },
  gather = { from = 180, to = 780 },
  hit = { from = 860, to = 860 },
  words = { from = 900, to = 1040 },
  leave = { from = 1850, to = 2150 },
}

M.COVERED = M.TIMES.enter.to / M.DURATION

-- changed lines up to which a commit is a jab, and a hook, anything larger is heavy
local JAB, HOOK = 20, 150
-- lines of the diff that fly, and how much of each
local MOST_LINES, MOST_GLYPHS = 14, 46
-- share of the gathering between the first line that leaves and the last one
local STAGGER = 0.45
-- the page steps back further than in a finisher, so the flying lines read over it
local DIM_PAGE = 0.16

local function beat(name, elapsed, curve)
  return battle.beat(M.TIMES, name, elapsed, curve)
end

-- the lines with something to show, spread over the whole diff
local function pick(lines)
  local out, step = {}, math.max(1, #lines / MOST_LINES)
  for index = 1, math.min(MOST_LINES, #lines) do
    out[index] = vim.fn.strcharpart(lines[math.floor((index - 1) * step) + 1], 0, MOST_GLYPHS)
  end
  return out
end

--- Reads a commit's diff: the lines that will fly and how hard it hits.
---@param diff string|nil a unified diff
---@return { added: string[], removed: string[], power: string }
function M.read_diff(diff)
  local lines, changed, in_hunk = { ["+"] = {}, ["-"] = {} }, 0, false
  for line in vim.gsplit(diff or "", "\n", { plain = true }) do
    if vim.startswith(line, "diff --git ") then
      in_hunk = false
    elseif vim.startswith(line, "@@") then
      in_hunk = true
    elseif in_hunk and lines[line:sub(1, 1)] then
      changed = changed + 1
      local text = vim.trim(line:sub(2):gsub("%c", " "))
      if text ~= "" then
        table.insert(lines[line:sub(1, 1)], text)
      end
    end
  end
  local power = changed <= JAB and "jab" or changed <= HOOK and "hook" or "heavy"
  return { added = pick(lines["+"]), removed = pick(lines["-"]), power = power }
end

-- where each line of the diff starts, down the screen and on alternate sides
local function lay_out(lines, columns, rows, shift)
  local out = {}
  for index, text in ipairs(lines) do
    local glyphs = vim.fn.split(text, "\\zs")
    local left = kit.noise(index, shift) * columns * 0.16 + 2
    local col = (index + shift) % 2 == 0 and left or columns - #glyphs - left
    out[index] = {
      glyphs = glyphs,
      col = math.max(1, math.floor(col)),
      row = math.floor(rows * (0.08 + 0.74 * (index - 0.5) / #lines)),
      start = #lines > 1 and (index - 1) / (#lines - 1) * STAGGER or 0,
    }
  end
  return out
end

--- Sets the stage of a commit.
---@param opts { columns: integer, lines: integer, page: string[][], figure: Figure, target?: BattleTarget, move: string, health: number, left: number, scars: string[], seed: integer, diff: { added: string[], removed: string[], power: string } } left is the health after the blow, scars the commits before it
---@return BattleScene
function M.plant(opts)
  local power = battle.POWERS[opts.diff.power]
  local blow = vim.tbl_extend("force", battle.spot(opts.move, #opts.scars + 1), power, {
    at = M.TIMES.hit.from,
    left = opts.left,
  })
  local scene = battle.plant({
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
    blows = { blow },
  })
  scene.dim = DIM_PAGE
  scene.added = lay_out(opts.diff.added, opts.columns, opts.lines, 1)
  scene.removed = lay_out(opts.diff.removed, opts.columns, opts.lines, 2)
  return scene
end

-- how far one line is into its flight
local function flown(line, elapsed)
  local span = M.TIMES.gather
  local along = ease.progress(math.max(0, elapsed - span.from), span.to - span.from)
  return math.max(0, math.min(1, (along - line.start) / (1 - STAGGER)))
end

local function put(rows, column, line, glyph, front, alpha)
  local row = rows[math.floor(line + 0.5) + 1]
  local cell = row and row[math.floor(column + 0.5) + 1]
  if cell and glyph ~= " " then
    row[math.floor(column + 0.5) + 1] =
      { glyph, kit.mix(cell[3], front, battle.stepped(alpha)), cell[3] }
  end
end

-- the added lines curl into the hand, the glyph nearest to it first
local function write_added(rows, scene, elapsed, colors)
  local hand_x, hand_y = scene.move.arm(scene, scene.blows[1])
  local shown = beat("rise", elapsed)
  for _, line in ipairs(scene.added) do
    local along = flown(line, elapsed)
    for index, glyph in ipairs(along < 1 and line.glyphs or {}) do
      local x, y = line.col + index, line.row * 2
      local far = math.min(1, math.abs(x - hand_x) / scene.columns)
      local pull = ease.ease("in_cubic", math.min(1, along * (1.5 - 0.5 * far)))
      if pull < 1 then
        local curl = math.sin(pull * math.pi) * scene.lines * 0.3
        put(
          rows,
          x + (hand_x - x) * pull,
          (y + (hand_y - y) * pull - curl) / 2,
          glyph,
          kit.mix(colors.added, 0xFFFFFF, pull * 0.6),
          shown
        )
      end
    end
  end
end

-- the removed lines come apart where they stood and fall as ash
local function write_removed(rows, scene, elapsed, colors)
  local shown = beat("rise", elapsed)
  for nth, line in ipairs(scene.removed) do
    local along = flown(line, elapsed)
    for index, glyph in ipairs(along < 1 and line.glyphs or {}) do
      local loose = math.max(0, along * 1.6 - kit.noise(index, nth) * 0.6)
      local fall = loose * loose * scene.lines * 0.16
      local ash = loose > 0.35 and (loose > 0.7 and "·" or "∙") or glyph
      local drift = (kit.noise(nth, index) - 0.5) * loose * 5
      put(
        rows,
        line.col + index + drift,
        line.row + fall,
        glyph == " " and " " or ash,
        colors.removed,
        shown * math.max(0, 1 - loose)
      )
    end
  end
end

-- what the lines gather into, whole when the last one arrives, and then the blow itself
local function draw_blow(scene, elapsed)
  local layer, blow = canvas.new(scene.columns, scene.lines), scene.blows[1]
  local full = beat("gather", elapsed)
  if full > 0.02 and elapsed < blow.at - aim.SWING then
    scene.move.charge(layer, scene, blow, full, elapsed)
  end
  scene.move.blow(layer, scene, blow, elapsed - blow.at)
  return layer
end

-- the commit's subject lands under the blow with the damage over it
local function write_words(rows, scene, elapsed, text, colors)
  local landed = battle.stepped(beat("words", elapsed, "in_cubic"))
  local alpha = battle.stepped((0.4 + 0.6 * landed) * (1 - beat("leave", elapsed)))
  if landed == 0 or alpha == 0 then
    return
  end
  local blow, room = scene.blows[1], scene.columns - 8
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  local subject = battle.slam(require("yggdrasil.ui.text").fit(text.title, room), landed, room)
  local wide = vim.fn.strdisplaywidth(subject)
  local col = math.floor(math.max(4, math.min(scene.columns - 4 - wide, x - wide / 2)))
  local line = math.min(scene.lines - 7, math.floor(y / 2 + scene.lines * 0.12) + 1)
  if scene.layers then
    line, col = scene.lines - 8, math.floor((scene.columns - wide) / 2)
  end
  battle.hush(
    rows,
    { column = col + wide / 2, line = line, wide = math.max(20, wide + 6), tall = 2.6 },
    0.9 * alpha,
    colors.night
  )
  battle.write(rows[line], col, subject, colors.title, alpha)
  local damage = tostring(math.max(1, math.floor((scene.health - blow.left) * 100 + 0.5)))
  local rise = math.floor(ease.ease("out_cubic", (elapsed - blow.at) / 700) * 2)
  battle.write(
    rows[scene.layers and line + 1 or math.max(1, line - 2 - rise)],
    scene.layers and math.floor(scene.columns / 2) - 1 or math.floor(x) - 1,
    damage,
    kit.mix(colors.light, 0xFFFFFF, 0.35),
    alpha
  )
end

--- How white the screen burns as the blow lands, only for a heavy one.
---@param scene BattleScene
---@param elapsed number
---@return number from 0 to 1
function M.flash(scene, elapsed)
  local blow, age = scene.blows[1], elapsed - M.TIMES.hit.from
  if blow.size <= 1 or age < 0 or age >= 130 then
    return 0
  end
  return 0.5 * (1 - age / 130)
end

--- The scene at a moment, a row of cells per line.
---@param scene BattleScene
---@param elapsed number
---@param colors table<string, integer> also added and removed
---@param text { name: string, title: string }
---@return table[][] rows every cell as { glyph, front color, back color }
function M.compose(scene, elapsed, colors, text)
  local rows = battle.paint(scene, elapsed, battle.held(scene, elapsed), {
    sparks = draw_blow(scene, elapsed),
    tint = scene.blows[1].spell and scene.blows[1].spell.color,
    flash = M.flash(scene, elapsed),
  }, colors)
  write_removed(rows, scene, elapsed, colors)
  write_added(rows, scene, elapsed, colors)
  local alpha = battle.stepped(beat("rise", elapsed) * (1 - beat("leave", elapsed)))
  battle.write_health(rows, scene, elapsed, text.name, colors, alpha)
  local blow = scene.blows[1]
  local name = blow.spell and blow.spell.name or blow.technique
  if name and elapsed < M.TIMES.words.from and scene.columns >= #name + 2 then
    battle.write(
      rows[scene.lines - 7],
      math.floor((scene.columns - #name) / 2),
      name,
      blow.spell and blow.spell.color or colors.light,
      alpha
    )
  end
  write_words(rows, scene, elapsed, text, colors)
  return rows
end

--- What the scene sounds like, in the order it plays.
---@return { at: number, sound: string }[]
function M.cues()
  return { { at = M.TIMES.hit.from, sound = "weapon" } }
end

return M
