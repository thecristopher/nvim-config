-- The opening: the World Tree grows out of the ground in dots, the thread climbs it, the
-- worlds light up over the water and the name rises on their reflection. Turns a moment into
-- cells with a glyph and two colors. Pure logic only, times are milliseconds.
local bit = require("bit")
local canvas = require("yggdrasil.opening.actions.canvas")
local growth = require("yggdrasil.opening.actions.growth")
local letters = require("yggdrasil.opening.actions.letters")
local ease = require("yggdrasil.motion.actions")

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

local NAME = "YGGDRASIL"
local LETTER_GAP = 17
local DUSK = 0.42

--- How far a beat has come, eased.
---@param name string a key of M.TIMES
---@param elapsed number
---@return number from 0 to 1
function M.beat(name, elapsed)
  local span = M.TIMES[name]
  local raw = ease.progress(math.max(0, elapsed - span.from), span.to - span.from)
  return ease.ease("in_out_sine", raw)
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

--- How full the crown is: a repo at rest still has leaves, a busy fortnight fills it.
---@param commits integer in the last two weeks
---@return number from 0.35 to 1
function M.leafage(commits)
  return 0.35 + 0.65 * (1 - math.exp(-math.max(0, commits) / 20))
end

local function noise(a, b)
  local x = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
  return x - math.floor(x)
end

-- the bark as short strokes from the oldest wood to the last twig
local function strokes(tree)
  local out = {}
  for _, node in ipairs(tree.nodes) do
    local parent = node.parent and tree.nodes[node.parent]
    if parent then
      local up = (tree.shape.ground - node.y) / tree.shape.ground
      local flare = 1 + 1.3 * math.exp(-up * 16)
      local r = node.age < 40 and node.r * flare or node.r
      out[#out + 1] = { parent.x, parent.y, node.x, node.y, r, node.age / tree.oldest }
    end
  end
  -- the roots come first, spreading over the island
  for index = -4, 4 do
    if index ~= 0 then
      local x, y = tree.shape.center + index * tree.shape.trunk * 0.35, tree.shape.ground - 3
      local far = index * tree.shape.trunk * 1.15
      for step = 1, 14 do
        local t = step / 14
        local nx = x + far * t
        local ny = tree.shape.ground - 3 + 6 * t * t + math.sin(t * 7 + index) * 1.2
        local px, py = out.px or x, out.py or y
        out[#out + 1] = { px, py, nx, ny, tree.shape.trunk * 0.32 * (1 - t) + 0.7, t * 0.15 }
        out.px, out.py = nx, ny
      end
      out.px, out.py = nil, nil
    end
  end
  table.sort(out, function(a, b)
    return a[6] < b[6]
  end)
  return out
end

-- one stroke of bark, round in the light that falls from the upper left, cracked in the shade
local function stamp(wood, s)
  local length = math.max(math.abs(s[3] - s[1]), math.abs(s[4] - s[2]), 1)
  local r = s[5]
  local reach = math.floor(r)
  for step = 0, length do
    local x = s[1] + (s[3] - s[1]) * step / length
    local y = s[2] + (s[4] - s[2]) * step / length
    for dy = -reach, reach do
      for dx = -reach, reach do
        if dx * dx + dy * dy <= r * r then
          local round = r < 1.5 and 0.75 or 0.62 - 0.42 * (dx / r) - 0.12 * (dy / r)
          local px, py = math.floor(x + dx), math.floor(y + dy)
          local crack = r > 2.5 and noise(px, math.floor(py / 5)) > round + 0.35
          if not crack then
            canvas.dot(wood, px, py, round)
          end
        end
      end
    end
  end
end

local function find_leaves(tree, fullness, lanterns, seed)
  local random = growth.random(seed + 7)
  local leaves, tips = {}, {}
  for _, node in ipairs(tree.nodes) do
    if node.carries <= 5 and node.age > 30 then
      tips[#tips + 1] = node
    end
  end
  for _, node in ipairs(tips) do
    for _ = 1, 8 do
      local x, y = node.x + (random() - 0.5) * 19, node.y + (random() - 0.5) * 12
      if random() < fullness and not growth.inside_world(tree.worlds, x, y) then
        leaves[#leaves + 1] = {
          x = x,
          y = y,
          age = node.age / tree.oldest,
          tone = random() < 0.24 and 2 or 1,
          shade = 0.45 + random() * 0.55,
          sway = random() * 6.28,
        }
      end
    end
  end
  local lit = {}
  for index = 1, math.min(lanterns, #tips) do
    local node = tips[1 + math.floor(random() * #tips)]
    lit[index] = { x = node.x, y = node.y + 3, age = index / lanterns }
  end
  return leaves, lit
end

-- the name in dots, centered on the water
local function carve(scene)
  local wide = -LETTER_GAP
  for letter in NAME:gmatch(".") do
    wide = wide + letters[letter].width + LETTER_GAP
  end
  local room = (scene.lines - scene.water - 5) * 4
  local scale = math.min(scene.columns * 2 * 0.66 / wide, room / 104)
  local name = canvas.new(scene.columns, scene.lines)
  local x = scene.columns - wide * scale / 2
  local y = scene.water * 4 + math.max(6, (room - 100 * scale) / 2 + 4)
  local radius = math.max(1, 5 * scale)
  local function at(point)
    return { x + point[1] * scale, y + point[2] * scale }
  end
  for letter in NAME:gmatch(".") do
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
  scene.name = name
  scene.name_top = math.floor(y / 4)
  scene.words_row = math.min(scene.lines - 3, math.ceil((y + 112 * scale) / 4))
end

-- how strongly the thread lights each cell, and how far up the thread that light comes from
local function light_map(scene)
  local thread = scene.tree.thread
  local reach = scene.tree.shape.trunk * 2.6
  local glow, from = {}, {}
  for line = 0, scene.water - 1 do
    for column = 0, scene.columns - 1 do
      local x, y = column * 2 + 1, line * 4 + 2
      local best, near = 0, reach * reach * 4
      for at = 1, #thread do
        local gap = (thread[at][1] - x) ^ 2 + (thread[at][2] - y) ^ 2
        if gap < near then
          best, near = at, gap
        end
      end
      if best > 0 then
        local cell = line * scene.columns + column
        glow[cell] = math.exp(-near / (reach * reach * 0.55))
        from[cell] = best / #thread
      end
    end
  end
  scene.glow, scene.glow_from = glow, from
end

-- a disc per world with a small horizon inside, dimmer toward its edge
local function hang(scene)
  scene.discs = {}
  for index, world in ipairs(scene.tree.worlds) do
    local disc = canvas.new(scene.columns, scene.lines)
    local r = world.r
    for dy = -math.ceil(r), math.ceil(r) do
      for dx = -math.ceil(r), math.ceil(r) do
        local far = math.sqrt(dx * dx + dy * dy) / r
        local ridge = r * (0.15 + 0.35 * noise(math.floor(dx / 2), index) - 0.3 * math.abs(dx) / r)
        local land = dy > r * 0.45 - ridge
        if far <= 1 and (far > 0.84 or land or noise(dx + index, dy) > 0.45) then
          canvas.dot(disc, world.x + dx, world.y + dy, land and 0.6 or 1)
        end
      end
    end
    scene.discs[index] = disc
  end
end

local function scatter_stars(scene, seed)
  local random = growth.random(seed + 3)
  scene.stars = {}
  for index = 1, math.floor(scene.columns * scene.water / 38) do
    scene.stars[index] = {
      cell = math.floor(random() * scene.water) * scene.columns
        + math.floor(random() * scene.columns),
      mask = random() < 0.5 and 1 or 16,
      beat = random() * 6.28,
    }
  end
end

--- Plants the scene for a screen, everything that never changes while it plays.
---@param opts { columns: integer, lines: integer, seed: integer, commits: integer, days: integer }
---@return table scene
function M.plant(opts)
  local scene = { columns = opts.columns, lines = opts.lines }
  scene.water = math.floor(opts.lines * 0.68)
  scene.tree = growth.grow(opts.columns * 2, scene.water * 4 - 6, opts.seed)
  scene.strokes = strokes(scene.tree)
  scene.wood = canvas.new(opts.columns, opts.lines)
  scene.stamped = 0
  scene.leaves, scene.lanterns =
    find_leaves(scene.tree, M.leafage(opts.commits), math.min(opts.days, 28), opts.seed)
  scatter_stars(scene, opts.seed)
  hang(scene)
  carve(scene)
  light_map(scene)
  return scene
end

local function grow_wood(scene, grown)
  while scene.stamped < #scene.strokes and scene.strokes[scene.stamped + 1][6] <= grown do
    scene.stamped = scene.stamped + 1
    stamp(scene.wood, scene.strokes[scene.stamped])
  end
end

-- the island the roots hold
local function draw_island(scene)
  if scene.island then
    return
  end
  scene.island = canvas.new(scene.columns, scene.lines)
  local shape = scene.tree.shape
  local half = shape.reach * 0.62
  for dx = -math.floor(half), math.floor(half) do
    local tall = 8 * (1 - (dx / half) ^ 2) + noise(math.floor(dx / 3), 5) * 2.5
    for up = 0, math.floor(tall) do
      if noise(dx, up) > 0.22 then
        canvas.dot(scene.island, shape.center + dx, scene.water * 4 - 1 - up, 0.3 + up / 14)
      end
    end
  end
end

-- the crown at this moment: leaves sway a dot, the ones let go fall to the water
local function draw_leaves(scene, elapsed)
  local out = { canvas.new(scene.columns, scene.lines), canvas.new(scene.columns, scene.lines) }
  local bloom = M.beat("bloom", elapsed)
  for index, leaf in ipairs(scene.leaves) do
    if leaf.age * 0.85 + leaf.sway * 0.02 < bloom then
      local wind = math.sin(elapsed / 900 + leaf.x / 38 + leaf.sway * 0.25)
      local x, y = leaf.x + (wind > 0.45 and 1 or wind < -0.45 and -1 or 0), leaf.y
      if index % 160 == 0 then
        local fall = (elapsed / 5200 + leaf.sway) % 1
        y = y + fall * (scene.water * 4 - 2 - y)
        x = x + math.sin(fall * 14 + leaf.sway) * 7
      end
      canvas.dot(out[leaf.tone], x, y, leaf.shade)
    end
  end
  return out
end

local function draw_thread(scene, climbed)
  local out, thread = canvas.new(scene.columns, scene.lines), scene.tree.thread
  local last = math.floor(climbed * (#thread - 1) + 0.5) + 1
  for at = 2, last do
    canvas.line(out, thread[at - 1], thread[at], 0.6, 1)
  end
  return out, climbed > 0 and climbed < 1 and thread[last] or nil
end

local function mix(from, to, t)
  t = t < 0 and 0 or t > 1 and 1 or t
  local r, g, b = math.floor(from / 65536), math.floor(from / 256) % 256, from % 256
  local tr, tg, tb = math.floor(to / 65536), math.floor(to / 256) % 256, to % 256
  return math.floor(r + (tr - r) * t) * 65536
    + math.floor(g + (tg - g) * t) * 256
    + math.floor(b + (tb - b) * t)
end

-- fewer distinct colors, so the scene settles on a few hundred highlight groups
local function settle(color, step)
  local r, g, b = math.floor(color / 65536), math.floor(color / 256) % 256, color % 256
  local function near(value)
    return math.min(255, math.floor(value / step + 0.5) * step)
  end
  return near(r) * 65536 + near(g) * 256 + near(b)
end

-- a layer shares its cells with the dots behind it, unless it is solid and hides them
local function lay(cells, layer, tone, light, solid)
  for cell, mask in pairs(layer.mask) do
    local under = not solid and cells[cell]
    local strength = light * (0.35 + 0.65 * layer.shade[cell])
    cells[cell] = { bit.bor(under and under[1] or 0, mask), tone, strength }
  end
end

-- everything above the water, back to front, as { dots, tone, light }
local function gather(scene, elapsed, light)
  local cells = {}
  for _, star in ipairs(scene.stars) do
    local twinkle = 0.35 + 0.3 * math.sin(elapsed / 700 + star.beat)
    cells[star.cell] = { star.mask, "star", twinkle }
  end
  lay(cells, scene.island, "ground", light)
  lay(cells, scene.wood, "bark", light)
  local wake = M.beat("wake", elapsed)
  local grown = M.beat("grow", elapsed)
  for index, disc in ipairs(scene.discs) do
    local lit = math.min(1, math.max(0, wake * 2.2 - index * 0.13))
    lay(cells, disc, "world" .. index, (0.16 + 0.84 * lit) * grown, true)
  end
  local leaves = draw_leaves(scene, elapsed)
  lay(cells, leaves[1], "leaf", light)
  lay(cells, leaves[2], "bud", light)
  for _, lantern in ipairs(scene.lanterns) do
    if lantern.age <= wake then
      local cell = math.floor(lantern.y / 4) * scene.columns + math.floor(lantern.x / 2)
      cells[cell] = { 54, "light", 0.8 + 0.2 * math.sin(elapsed / 500 + lantern.x) }
    end
  end
  local thread, tip = draw_thread(scene, M.beat("thread", elapsed))
  lay(cells, thread, "thread", 1)
  return cells, tip
end

-- how much of the thread's light reaches a cell, more around the spark at its tip
local function glow_at(scene, cell, climbed, tip)
  local glow = scene.glow[cell]
  local lit = glow and scene.glow_from[cell] <= climbed and glow or 0
  if tip then
    local x, y = cell % scene.columns * 2 + 1, math.floor(cell / scene.columns) * 4 + 2
    local gap = (tip[1] - x) ^ 2 + (tip[2] - y) ^ 2
    lit = math.max(lit, 1.4 * math.exp(-gap / 130))
  end
  return lit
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
  grow_wood(scene, M.beat("grow", elapsed))
  draw_island(scene)
  local wake, climbed = M.beat("wake", elapsed), M.beat("thread", elapsed)
  local out = 1 - M.beat("leave", elapsed)
  local dawn = math.min(1, elapsed / 1200) * out * (0.55 + 0.45 * wake)
  local cells, tip = gather(scene, elapsed, DUSK + (1 - DUSK) * wake)
  local named = M.beat("name", elapsed)
  local rows = {}

  local function above(line, column)
    local cell = line * scene.columns + column
    local held, lit = cells[cell], glow_at(scene, cell, climbed, tip)
    local back = mix(sky(scene, colors, line, column, dawn), colors.thread, lit * 0.3 * out)
    if not held then
      return 0, back, back
    end
    if held[2] == "bark" and held[1] == 255 then
      back = mix(back, colors.bark, 0.3 * out)
    end
    local front = mix(colors.night, colors[held[2]], held[3] * out)
    return held[1], mix(front, colors.thread, held[2] == "thread" and 0 or lit * 0.55 * out), back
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

  for line = 0, scene.lines - 1 do
    local row = {}
    for column = 0, scene.columns - 1 do
      local mask, front, back = (line < scene.water and above or below)(line, column)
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
      row[column + 1] = { canvas.GLYPHS[mask], settle(front, 12), settle(back, 4) }
    end
    rows[line + 1] = row
  end
  return rows
end

return M
