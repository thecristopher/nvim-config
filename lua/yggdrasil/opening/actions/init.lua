-- The opening: a world rises over the water in dots (scenes/ holds one per world, and the World Tree
-- for the ones without their own) and the name rises on its reflection. This is the stage every
-- scene shares: its beats, its water, its name. Pure logic only, times are milliseconds.
local bit = require("bit")
local canvas = require("yggdrasil.opening.actions.canvas")
local kit = require("yggdrasil.opening.actions.kit")
local letters = require("yggdrasil.opening.actions.letters")
local ease = require("yggdrasil.motion.actions")
local mix = kit.mix

local M = {}

M.MIN_COLUMNS = 80
M.MIN_LINES = 24

M.TIMES = {
  grow = { from = 200, to = 3000 },
  bloom = { from = 1500, to = 3900 },
  thread = { from = 2900, to = 4400 },
  wake = { from = 4200, to = 5200 },
  name = { from = 4500, to = 5600 },
  words = { from = 5300, to = 6000 },
  leave = { from = 9800, to = 10600 },
}

-- the same beats in a hurry, for a tree that rises behind something you can already use
M.ARRIVAL = {
  grow = { from = 0, to = 1100 },
  bloom = { from = 450, to = 1700 },
  thread = { from = 1300, to = 2200 },
  wake = { from = 2000, to = 2700 },
  name = { from = 1900, to = 2900 },
  words = { from = 2400, to = 3000 },
}

-- where every beat stands once the tree is grown, for the places it lives in after the opening
local GROWN = { grow = 1, bloom = 1, thread = 1, wake = 1, name = 1, words = 1, leave = 0 }

local NAME = "YGGDRASIL"
local LETTER_GAP = 17

-- the scenes a region can name in its skin
M.SCENES = {
  tree = require("yggdrasil.opening.actions.scenes.tree"),
  shadowfell = require("yggdrasil.opening.actions.scenes.shadowfell"),
  limgrave = require("yggdrasil.opening.actions.scenes.limgrave"),
  limbo = require("yggdrasil.opening.actions.scenes.limbo"),
}

--- How far a beat has come, eased.
---@param name string a key of M.TIMES
---@param elapsed number
---@param times? table<string, { from: integer, to: integer }> the opening's by default
---@return number from 0 to 1
function M.beat(name, elapsed, times)
  local span = (times or M.TIMES)[name]
  local raw = ease.progress(math.max(0, elapsed - span.from), span.to - span.from)
  return ease.ease("in_out_sine", raw)
end

local function beat_of(scene, name, elapsed)
  -- a journey keeps some beats in its own hands
  if scene.held and scene.held[name] then
    return scene.held[name]
  end
  if scene.arriving and M.ARRIVAL[name] then
    return M.beat(name, elapsed, M.ARRIVAL)
  end
  return scene.grown and GROWN[name] or M.beat(name, elapsed)
end

---@param elapsed number since the tree began to arrive
---@return boolean
function M.arrived(elapsed)
  return elapsed >= M.ARRIVAL.words.to
end

---@param elapsed number
---@return boolean
function M.over(elapsed)
  return elapsed >= M.TIMES.leave.to
end

---@param elapsed number
---@return number from 0 to 1
function M.words_alpha(elapsed)
  return M.beat("words", elapsed) * (1 - M.beat("leave", elapsed))
end

--- What keeps the opening from playing here, nil when it can.
---@param here { enabled: boolean, motion: boolean, columns: integer, lines: integer }
---@return string|nil
function M.blocked(here)
  if not here.enabled then
    return "vim.g.yggdrasil_opening is off"
  end
  if not here.motion then
    return "motion is off"
  end
  if here.columns < M.MIN_COLUMNS or here.lines < M.MIN_LINES then
    return ("it needs at least %d columns and %d lines"):format(M.MIN_COLUMNS, M.MIN_LINES)
  end
  return nil
end

--- How full a scene is: a repo at rest still has some life, a busy fortnight fills it.
---@param commits integer in the last two weeks
---@return number from 0.35 to 1
function M.leafage(commits)
  return 0.35 + 0.65 * (1 - math.exp(-math.max(0, commits) / 20))
end

--- Whether every letter of a word can be carved.
---@param word string
---@return boolean
function M.carvable(word)
  return word:match("^%u+$") ~= nil
    and vim.iter(vim.split(word, "")):all(function(letter)
      return letters[letter] ~= nil
    end)
end

-- the name in dots, centered on the water
local function carve(scene, word)
  scene.name, scene.name_top = canvas.new(scene.columns, scene.lines), scene.lines
  local footer = scene.footer
  scene.words_row = scene.lines - footer + 2
  if not word then
    return
  end
  local wide = -LETTER_GAP
  for letter in word:gmatch(".") do
    wide = wide + letters[letter].width + LETTER_GAP
  end
  local room = (scene.lines - scene.water - footer) * 4
  local scale = math.min(scene.columns * 2 * 0.66 / wide, room / 104)
  local name = canvas.new(scene.columns, scene.lines)
  local x = scene.columns - wide * scale / 2
  local y = scene.water * 4 + math.max(6, (room - 100 * scale) / 2 + 4)
  local radius = math.max(1, 5 * scale)
  local function at(point)
    return { x + point[1] * scale, y + point[2] * scale }
  end
  for letter in word:gmatch(".") do
    local shape = letters[letter]
    for _, piece in ipairs(canvas.pieces(shape.strokes)) do
      canvas.line(name, at(piece[1]), at(piece[2]), radius, 1)
    end
    if shape.diamond then
      local center = at(shape.diamond)
      canvas.line(name, center, center, radius * 1.5, 1)
    end
    x = x + (shape.width + LETTER_GAP) * scale
  end
  scene.name, scene.named = name, true
  scene.name_top = math.floor(y / 4)
  scene.words_row = math.min(scene.words_row, math.ceil((y + 112 * scale) / 4))
end

--- Plants the scene for a screen, everything that never changes while it plays. A grown scene
--- skips the opening's timeline, water is the share of the lines above it, and name false or a word
--- it cannot carve leaves the water clear. here is the world the thread climbs to, sealed the ones
--- that never light up. arriving grows it in a hurry, melt is how many of the last lines sink into
--- the night and footer how many the name leaves free under it. scene names one of M.SCENES.
---@param opts { columns: integer, lines: integer, seed: integer, commits: integer, days: integer, grown?: boolean, arriving?: boolean, water?: number, name?: string|false, here?: integer, sealed?: table<integer, true>, melt?: integer, footer?: integer, scene?: string }
---@return table scene
function M.plant(opts)
  local scene = { columns = opts.columns, lines = opts.lines, grown = opts.grown }
  scene.here, scene.sealed = opts.here, opts.sealed or {}
  scene.arriving, scene.melt, scene.footer = opts.arriving, opts.melt or 0, opts.footer or 5
  scene.water = math.floor(opts.lines * (opts.water or 0.68))
  scene.stage = M.SCENES[opts.scene] or M.SCENES.tree
  kit.scatter_stars(scene, opts.seed)
  scene.stage.plant(scene, {
    seed = opts.seed,
    here = opts.here,
    leafage = M.leafage(opts.commits),
    days = math.min(opts.days, 28),
  })
  local name = opts.name == nil and NAME or opts.name
  carve(scene, name and M.carvable(name) and name or nil)
  return scene
end

local CHANNELS = { 65536, 256, 1 }

-- fewer distinct colors, so the scene settles on a few hundred highlight groups. The steps are of
-- strength over the night: rounding every channel alone would tint the grays, and an empty cell keeps
-- the exact color of the page around it
local function settle(color, step, night)
  local apart, from, strongest = {}, {}, 0
  for index, place in ipairs(CHANNELS) do
    from[index] = math.floor(night / place) % 256
    apart[index] = math.floor(color / place) % 256 - from[index]
    strongest = math.max(strongest, math.abs(apart[index]))
  end
  if strongest == 0 then
    return night
  end
  local scale = math.floor(strongest / step + 0.5) * step / strongest
  local hue, out = step / 3, 0
  for index, place in ipairs(CHANNELS) do
    local value = from[index] + math.floor(apart[index] * scale / hue + 0.5) * hue
    out = out + math.max(0, math.min(255, math.floor(value + 0.5))) * place
  end
  return out
end

-- the same colors come back in every frame, so each scene remembers what they settled on. Past this
-- many it forgets them all, or a day of leaves in the wind would keep piling them up
local REMEMBERED = 8192

-- settle for one step of a scene, remembering its answers while the night stays the same
local function settler(scene, step, night)
  scene.settled = scene.settled or {}
  local memory = scene.settled[step]
  if not memory or memory.night ~= night or memory.count > REMEMBERED then
    memory = { night = night, count = 0, known = {} }
    scene.settled[step] = memory
  end
  local known = memory.known
  return function(color)
    local out = known[color]
    if not out then
      out = settle(color, step, night)
      known[color], memory.count = out, memory.count + 1
    end
    return out
  end
end

local function flip(mask)
  local out = 0
  for _, pair in ipairs({
    { 1, 64 },
    { 2, 4 },
    { 4, 2 },
    { 64, 1 },
    { 8, 128 },
    { 16, 32 },
    { 32, 16 },
    { 128, 8 },
  }) do
    if bit.band(mask, pair[1]) ~= 0 then
      out = out + pair[2]
    end
  end
  return out
end

local function sky(scene, colors, line, column, dawn)
  local up = 1 - line / scene.water
  local cloud = 0.9 * math.max(0, math.sin(column * 0.045 + line * 0.11 + 1.2)) ^ 3
  return mix(colors.night, colors.sky, dawn * (0.1 + 0.32 * (1 - up) + 0.22 * cloud))
end

--- The scene at a moment, a row of cells per line.
---@param scene table from M.plant
---@param elapsed number
---@param colors table<string, integer> a color per tone, with night, sky and water
---@return table[][] rows every cell as { glyph, front color, back color }
function M.compose(scene, elapsed, colors)
  local function beat(name)
    return beat_of(scene, name, elapsed)
  end
  local wake = beat("wake")
  local out = 1 - beat("leave")
  local dawn = math.min(1, elapsed / 1200) * out * (0.55 + 0.45 * wake)
  local cells, glow_at = scene.stage.frame(scene, elapsed, beat)
  local body, pure = scene.stage.BODY, scene.stage.PURE
  local named = scene.named and beat("name") or 0
  -- a tree that stays up for hours settles on fewer colors than one that passes by
  local ink = settler(scene, scene.grown and 32 or 12, colors.night)
  local page = settler(scene, scene.grown and 6 or 4, colors.night)
  local rows = {}

  local function above(line, column)
    local cell = line * scene.columns + column
    local held = cells[cell]
    local lit, lamp = glow_at(cell)
    lamp = colors[lamp or "thread"]
    local back = mix(sky(scene, colors, line, column, dawn), lamp, lit * 0.3 * out)
    if not held then
      return 0, back, back
    end
    local tone = held[2]
    if body[tone] and held[1] == 255 then
      back = mix(back, mix(colors.night, colors[tone], held[3]), body[tone] * out)
    end
    local front = mix(colors.night, colors[tone], held[3] * out)
    return held[1], mix(front, lamp, pure[tone] and 0 or lit * 0.55 * out), back
  end

  -- the water gives back what stands over it, broken by the waves and lost with the depth
  local function below(line, column)
    local depth = line - scene.water
    local wave = math.sin(line * 1.7 + elapsed / 420) + math.sin(line * 0.6 - elapsed / 610)
    local from = math.min(
      scene.columns - 1,
      math.max(0, column + math.floor(wave * (0.4 + depth * 0.12) + 0.5))
    )
    local mask, front, back = above(math.max(0, scene.water - 1 - math.floor(depth * 1.5)), from)
    local lost = 0.42 + 0.5 * depth / (scene.lines - scene.water)
    local broken = (line + math.floor(elapsed / 600)) % 3 == 0
    local held = broken and bit.band(mask, 90) or mask
    return flip(held), mix(front, colors.water, lost), mix(back, colors.water, 0.45)
  end

  -- the last lines sink into the night, so whatever stands under the scene has no edge over it
  local function melted(line)
    local into = scene.melt > 0 and (line - scene.lines + scene.melt + 1) / scene.melt or 0
    return ease.ease("in_out_sine", math.max(0, into))
  end

  for line = 0, scene.lines - 1 do
    local row, sunk = {}, melted(line)
    for column = 0, scene.columns - 1 do
      local mask, front, back = (line < scene.water and above or below)(line, column)
      front, back = mix(front, colors.night, sunk), mix(back, colors.night, sunk)
      local letter = scene.name.mask[line * scene.columns + column]
      -- the name is lit from its middle letter outward
      local far = math.abs(column - scene.columns / 2) / (scene.columns / 2)
      local shown = math.min(1, math.max(0, named * 1.7 - far)) * out
      if letter and shown > 0 then
        local shine = 1 - (line - scene.name_top) / math.max(1, scene.words_row - scene.name_top)
        mask, front = letter, mix(back, mix(colors.thread, 0xFFFFFF, shine * 0.6), shown)
      elseif named > 0 and line >= scene.name_top - 1 and line <= scene.words_row + 1 then
        front = mix(front, back, 0.75 * named)
      end
      row[column + 1] = { canvas.GLYPHS[mask], ink(front), page(back) }
    end
    rows[line + 1] = row
  end
  return rows
end

return M
