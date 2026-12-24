local graphics = require("yggdrasil.cinema.ghostty")
local aim = require("yggdrasil.cinema.actions.aim")
local omens = require("yggdrasil.cinema.actions.omens")
local spells = require("yggdrasil.cinema.actions.spells")
local ash = require("yggdrasil.cinema.actions.ash")
local rift = require("yggdrasil.cinema.actions.rift")
local clash = require("yggdrasil.cinema.actions.clash")
local M = {}

-- Four original resolution poses per sheet. The extra width leaves room for hair.
local function pose(clock)
  local frame = math.floor(clock / 95) % 24
  return "pose" .. math.floor(frame / 4), frame % 2 * 1450, math.floor(frame / 2) % 2 * 1254
end

local function embers(view, x, y, phase)
  local pulse = math.sin(phase * 2)
  graphics.place(view, "amber", 4, x + 637 + 18 * pulse, y + 343 - 15 * pulse)
  for i = 1, 16 do
    local age = (phase / 4 + i * 0.618) % 1
    local dx = math.sin(i * 17 + phase) * (60 + 260 * age)
    graphics.place(view, "star", 5, x + 841 + dx, y + 523 - 510 * age)
  end
end

local function impacts(view, scene, elapsed, sx, sy)
  local recoil = 0
  for _, blow in ipairs(scene.blows) do
    local age = elapsed - blow.at
    if blow.spell and view.ids.spells and age < 210 then
      spells.draw(view, scene, blow, age, sx, sy)
    end
    if age >= 0 and age < 170 then
      local x, y = aim.on_boss(scene, blow.x, blow.y)
      if not blow.spell or not view.ids.spells then
        graphics.place(view, "hit", 6, (x + sx) * view.cw - 260, (y / 2 + sy) * view.ch - 260)
      end
      recoil = -blow.side * (1 - age / 170) * 18
    end
  end
  return recoil
end

local fragments = require("yggdrasil.cinema.actions.fragments")
local battle = require("yggdrasil.cinema.actions.battle")
local INTRO, WAKE, STILL = 2200, 1940, 1640
M.HOLD = INTRO + STILL

--- Keep impacts and cues on the fight clock while the eyes open.
function M.elapsed(clock, rise)
  local first = math.max(0, math.min(INTRO, clock - rise))
  local second = math.max(0, math.min(STILL, clock - INTRO - WAKE))
  return clock - first - second
end

local function origin(view, phase, effect)
  if effect then
    local x = (view.w - 960) / 2 + 9 * math.sin(phase)
    return math.floor(x), math.floor((view.h * 0.88 - 960) / 2)
  end
  local x = (view.w - 1254) / 2 + 21 * math.sin(phase)
  local y = (view.h * 0.88 - 1254) / 2 + 20 * math.cos(phase)
  return math.floor(math.max(0, math.min(x, view.w - 1430))), math.floor(y)
end

local function compact_pose(frozen)
  local frame = math.floor(frozen / 150) % 12
  local rect = { frame % 2 * 960, math.floor(frame / 2) % 2 * 960, 960, 960 }
  return "pose" .. math.floor(frame / 4), rect
end

--- Freeze the pose at the kick. Ghostty translates cropped textures, so keep the
--- matching glass pieces on that same trajectory without an independent spin.
function M.prepare(scene)
  local view = scene.layers
  local effect = scene.figure.effect
  local clock = scene.times.kick.to + INTRO
  local x, y = origin(view, clock / 420, effect)
  if scene.move.clash then
    graphics.clash(view, scene.move.clash, scene.figure.layers)
    if view.ids.foe and scene.move.cut then
      view.slope = math.tan(scene.move.cut) * view.ch / (2 * view.cw)
      graphics.edge(view, view.slope)
    end
  end
  if effect and scene.move.wave then
    ash.prepare(scene, x, y, compact_pose(clock))
    return true
  end
  local path = vim.api.nvim_get_runtime_file(scene.figure.layers .. "/kick.idx", false)[1]
  local file = path and io.open(path, "rb")
  if not file then
    return false
  end
  local width, height = effect and 960 or 1450, effect and 960 or 1254
  local packed = file:read(width * height + 1025)
  file:close()
  local pixels = fragments.expand(packed, width * height)
  if not pixels then
    return false
  end
  local box = { x = x, y = y, w = width, h = height, cw = view.cw, ch = view.ch }
  local seeds = scene.move.cut and rift.seeds(scene) or scene.glass.shards
  local parts, bytes, w, h = fragments.pack(seeds, box, pixels)
  if not graphics.fragments(view, bytes, w, h) then
    return false
  end
  view.parts = parts
  if scene.move.cut then
    return true
  end
  for _, shard in ipairs(scene.glass.shards) do
    omens.scatter(effect, shard)
  end
  return true
end

local function shatter(view, scene, seconds, sx, sy)
  if scene.move.cut then
    local dx, dy = rift.slide(scene, seconds)
    for _, part in ipairs(view.parts) do
      local x = part.x + (sx + part.seed.side * dx) * view.cw
      local y = part.y + (sy + part.seed.side * dy) * view.ch
      graphics.crop(view, "glass", -1, x, y, { part.u, part.v, part.w, part.h })
    end
    return
  end
  if view.ash then
    return ash.draw(view, seconds, sx, sy)
  end
  for _, part in ipairs(view.parts) do
    local x, y, rect = fragments.position(part, seconds, view, sx, sy)
    if x then
      graphics.place(view, "glass", -1, x, y, rect)
    end
  end
end

local function awakening(view, x, y, age)
  local frame = math.min(23, math.floor(age / 55))
  local eyes = { frame % 4 * 288, math.floor(frame / 4) * 128, 288, 128 }
  graphics.place(view, "eyes", 4, x + 895, y + 460, eyes)
  for i = 1, 22 do
    local angle = i * 2.4 + age / 1150
    local r = 540 + 133 * math.cos(i * 51 + age / 680)
    local px = view.w / 2 + r * math.cos(angle)
    local py = view.h * 0.43 + r * math.sin(angle)
    graphics.place(view, "star", 5, px, py)
  end
end

local function champion(view, effect, x, y, frozen, age)
  local awake = age >= 0
  local power = awake and math.min(1, age / STILL) or 0
  local pulse = math.sin(math.pi * power)
  local cx, cy = x + 480, y + 480
  graphics.place(view, awake and "eclipse" or "moon", -2, view.w / 2 - 540, math.max(0, cy - 540))
  for i = 1, awake and 32 or 14 do
    local dx, dy = omens.spark(effect, i, frozen + math.max(0, age), awake)
    graphics.place(view, "star", i % 3 == 0 and 4 or -2, cx + dx - 24, cy + dy - 24)
  end
  local sheet, rect = compact_pose(frozen)
  local lift = effect == "radahn" and 78 or 20
  graphics.crop(view, sheet, -1, x, y - math.floor(pulse * lift), rect)
end

local function portrait(view, scene, clock, x, y, frozen)
  local times = scene.times
  local age = times.kick and clock - INTRO - WAKE or -1
  if scene.figure.effect then
    return champion(view, scene.figure.effect, x, y, frozen, age)
  end
  if age >= 0 then
    local rise = math.max(0, math.min(1, age / STILL))
    local lift = math.sin(math.pi * rise)
    y = y - math.floor(43 * lift)
    graphics.place(view, "eclipse", -2, view.w / 2 - 730, 8 + 27 * lift)
    awakening(view, x, y, age)
  else
    local phase = frozen / 420
    graphics.place(
      view,
      "moon",
      -2,
      view.w / 2 - 700 - 15 * math.sin(phase),
      22 + 14 * math.cos(phase)
    )
    embers(view, x, y, phase)
  end
  local sheet, u, v = pose(frozen)
  graphics.crop(view, sheet, -1, x, y, { u, v, 1450, 1254 })
end

local function pose_clock(times, elapsed, clock)
  if not times.kick then
    return clock
  end
  local along = math.max(0, math.min(1, (elapsed - 1740) / (WAKE - 1740)))
  return math.min(clock + along * (times.kick.to - WAKE), times.kick.to + INTRO)
end

--- The clock keeps moving while the fight holds before the first and last blows.
function M.draw(view, scene, elapsed, clock)
  local times = scene.times
  if view.closed or elapsed < times.rise.from then
    return
  end
  if (times.shatter and elapsed >= times.shatter.to) or elapsed >= times.leave.from then
    return graphics.commit(view, true)
  end
  local sx, sy = battle.shake(scene, elapsed)
  if times.shatter and elapsed >= times.shatter.from then
    shatter(view, scene, (elapsed - times.shatter.from) / 1000, sx, sy)
  else
    local frozen = pose_clock(times, elapsed, clock)
    local x, y = origin(view, frozen / 420, scene.figure.effect)
    local recoil = impacts(view, scene, elapsed, sx, sy)
    if not times.kick or elapsed < times.kick.to then
      local rise = math.max(0, 1 - (elapsed - times.rise.from) / (times.rise.to - times.rise.from))
      x = math.max(0, math.min(x + recoil, view.w - (scene.figure.effect and 960 or 1430)))
      y = math.max(0, y + 115 * rise ^ 3)
    end
    portrait(view, scene, clock, x + sx * view.cw, y + sy * view.ch, frozen)
  end
  if view.ids.foe then
    clash.draw(view, scene, clock - INTRO - WAKE, elapsed, sx, sy)
  end
  graphics.commit(view)
end

return M
