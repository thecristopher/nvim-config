-- Aelith, unarmed: every punch cracks the screen, and a kick breaks it like glass over the light of
-- grace.
local aim = require("yggdrasil.cinema.actions.aim")
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")
local glass = require("yggdrasil.cinema.actions.glass")
local kit = require("yggdrasil.opening.actions.kit")

local M = {
  light = "peach",
  cracks = true,
  clash = "images/cinema/aelith",
  flash = { kick = 0.95, shatter = 0.5 },
  spots = {
    { x = -16, y = 46, side = -1 },
    { x = 17, y = 36, side = 1 },
    { x = -9, y = 62, side = -1 },
    { x = 12, y = 54, side = 1 },
    { x = -12, y = 34, side = -1 },
    { x = 5, y = 48, side = 1 },
  },
}

function M.arm(scene, blow)
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  return x + blow.side * scene.lines * 1.3, y + scene.lines * 0.3
end

-- the fist fills with light and trembles once it is full
function M.charge(layer, scene, blow, full, elapsed)
  local x, y = M.arm(scene, blow)
  local radius = scene.lines * 0.22 * blow.size * full + 1
  local tremble = full > 0.9 and 0.75 * math.sin(elapsed / 9) or 0
  aim.disc(layer, x + tremble, y, radius, 0.6 + 0.4 * full)
  aim.sparks(layer, x, y, radius, scene.lines * 0.9 * blow.size, full, elapsed)
end

function M.blow(layer, scene, blow, age)
  if age < 0 and age >= -aim.SWING then
    local along = 1 + age / aim.SWING
    local x, y = aim.on_boss(scene, blow.x, blow.y)
    local ax, ay = M.arm(scene, blow)
    local function on_way(share)
      return { (ax + (x - ax) * share) * 2, (ay + (y - ay) * share) * 2 }
    end
    canvas.line(layer, on_way(along * 0.45), on_way(along), 1.5, 0.6)
    canvas.line(layer, on_way(along), on_way(along), 4 * blow.size, 1)
  end
  aim.burst(layer, scene, blow, age)
end

-- the kick sweeps in as a crescent, thick where the foot is
function M.sweep(scene, age, swing)
  local swung = ease.ease("in_cubic", ease.progress(age + swing, swing))
  local reach = scene.lines * 3.4
  local x, y = scene.heart.x * 2, scene.heart.y * 2
  local from, bend = { x + reach, y + reach * 0.5 }, { x + reach * 0.85, y - reach * 0.5 }
  return function(along)
    local t = math.max(0, swung - 0.55 * (1 - along))
    return kit.curve(from, bend, { x, y }, t)
  end
end

function M.final(layer, scene, age, swing)
  if age < -swing or age > 60 then
    return
  end
  local point = M.sweep(scene, age, swing)
  local px, py = point(0)
  for step = 1, 24 do
    local along = step / 24
    local nx, ny = point(along)
    canvas.line(layer, { px, py }, { nx, ny }, 0.5 + 6 * along * along, along)
    px, py = nx, ny
  end
end

-- the pane in pieces, every shard on its own way and darker the longer it falls
function M.scatter(scene, cells, seconds, left)
  local flights, out = {}, {}
  for index, shard in ipairs(scene.glass.shards) do
    flights[index] = glass.flight(shard, seconds)
  end
  for cell = 0, scene.columns * scene.lines - 1 do
    local held = cells[cell]
    local x, y = flights[scene.glass.shard_of[cell]](
      cell % scene.columns,
      math.floor(cell / scene.columns) * 2
    )
    local column, line = math.floor(x + 0.5), math.floor(y / 2 + 0.5)
    if column >= 0 and column < scene.columns and line >= 0 and line < scene.lines then
      local spot = line * scene.columns + column
      if held then
        out[spot] = { held[1], held[2], held[3] * left, true }
      elseif not out[spot] then
        out[spot] = { " ", "page", 0, true }
      end
    end
  end
  return out
end

-- rays from where the kick landed
function M.backlight(scene, power, elapsed)
  local turn = elapsed / 870
  return function(column, line)
    local dx, dy = column - scene.heart.x, line * 2 - scene.heart.y
    local far = math.sqrt(dx * dx + dy * dy) / scene.columns
    local ray = 0.5 + 0.5 * math.sin(math.atan2(dy, dx) * 9 + turn)
    return power * (math.exp(-far * far * 26) * 0.75 + ray * ray * math.exp(-far * 3.2) * 0.42)
  end
end

return M
