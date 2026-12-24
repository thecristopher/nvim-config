-- The portraits sit above the live fight. The blade follows the same heart
-- and camera shake as the page and the two pieces of the boss.
local graphics = require("yggdrasil.cinema.ghostty")
local M = {}

local function progress(age, start, duration)
  return math.max(0, math.min(1, (age - start) / duration))
end

local function sparks(view, x, y, age)
  if age < 0 or age > 530 then
    return
  end
  if age < 110 then
    graphics.crop(view, "hit", 6, x - 260, y - 260, { 0, 0, 520, 520 })
  end
  for i = 1, 26 do
    local angle = i * 2.4
    local radius = age * (1.3 + 0.65 * math.cos(i * 7))
    local dx = radius * math.cos(angle)
    local dy = radius * math.sin(angle) + age * age * 0.0006
    graphics.place(view, "star", 5, x + dx - 24, y + dy - 24)
  end
end

-- The inside edges cross the middle of each texture 74px from its end.
-- Slide in on separate beats. Leave a lane for the boss, then close it.
local function panels(view, cx, cy, age, swing)
  local scale = view.panel / 1024
  local room = math.min(310 * scale, (view.w - 940 * scale) / 4)
  local meet = progress(age, 570, 310) ^ 2
  local bounce = math.sin(math.pi * progress(age, 880, 330))
  local pull = progress(age, 1250, 460) ^ 2
  local gap = 7 + room * (1 - meet + 0.34 * bounce + 0.86 * pull) + swing ^ 3 * view.w * 0.42
  local push = math.min(70, room / 2) * math.sin((age - 880) / 150)
  local tremor = meet * (1 - progress(age, 880, 380)) * 16
  local x = (cx + view.w / 2) / 2 + push + tremor * math.sin(age / 14)
  local y = math.max(464, math.min(cy + 76, view.h - 5 * view.ch - 460))
  local open = progress(age, 260, 390)
  local height = math.floor(scale * (212 + 812 * (1 - (1 - open) ^ 2) - 570 * pull))
  local top = math.floor((view.panel - height) * 0.36)
  for side = -1, 1, 2 do
    local left = side == -1
    local flight = (1 - progress(age, left and 0 or 120, 350)) ^ 3
    local dx = side * (gap + flight * view.w / 2)
    local dy = -side * (flight * 195 + 75 * scale * (1 - meet) + swing ^ 2 * 290)
    local px = x + dx - scale * (left and 950 or 74)
    local py = y + dy - view.panel / 2 + top + tremor * math.cos(age / 17)
    local visible = math.min(height, view.h - 6 * view.ch - math.ceil(py))
    graphics.crop(view, left and "hero" or "foe", 3, px, py, { 0, top, view.panel, visible })
  end
  sparks(view, x, y, age - 880)
end

--- Follow the same moving tip and the same impact point as the page.
local function slash(view, scene, elapsed, sx, sy)
  local kick = scene.times.kick
  local run = math.min(1, (elapsed - kick.from) / (kick.to - kick.from))
  local cx = (scene.heart.x + sx) * view.cw
  local cy = (scene.heart.y / 2 + sy) * view.ch
  local tip = cx + (run - 0.5) * view.w * 1.3 * math.cos(scene.move.cut)
  for x = 0, math.min(view.w - 1, tip), 24 do
    local y = cy + (x + 12 - cx) * view.slope
    graphics.crop(view, "edge", 7, x, y - 16, { 0, 0, 24, 32 })
  end
  graphics.crop(view, "hit", 8, tip - 260, cy + (tip - cx) * view.slope - 260, { 0, 0, 520, 520 })
end

function M.draw(view, scene, age, elapsed, sx, sy)
  local kick = scene.times.kick
  if age >= 0 and elapsed < kick.to then
    local swing = progress(elapsed, kick.from, kick.to - kick.from)
    panels(view, scene.heart.x * view.cw, scene.heart.y * view.ch / 2, age, swing)
  end
  if elapsed >= kick.from and elapsed < kick.to + 90 then
    slash(view, scene, elapsed, sx, sy)
  end
end

return M
