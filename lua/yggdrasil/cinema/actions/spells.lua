-- The spell sheet has one column per spell and four sizes per column.
local aim = require("yggdrasil.cinema.actions.aim")
local graphics = require("yggdrasil.cinema.ghostty")
local M = {}
local SIZE = 384

local function glow(view, spell, level, x, y)
  local half = 27 + level * 55
  local u, v = spell.column * SIZE + SIZE / 2 - half, level * SIZE + SIZE / 2 - half
  graphics.crop(view, "spells", 7, x - half, y - half, { u, v, half * 2, half * 2 })
end

local function trail(view, spell, ax, ay, x, y, progress)
  for i = 6, 0, -1 do
    local t = progress - i * 0.046
    if t >= 0 and t <= 1 then
      local px = ax + (x - ax) * t
      local py = ay + (y - ay) * t
      local arc = math.sin(t * math.pi)
      if spell.column == 0 then
        py = py - arc * 135
      elseif spell.column == 1 then
        px = px + arc * math.sin(t * 13) * 45
      end
      glow(view, spell, i == 0 and 2 or i <= 2 and 1 or 0, px, py)
    end
  end
end

--- Draw a casting point, flight and burst in the same coordinates as the scars.
---@param view table
---@param scene BattleScene
---@param blow BattleBlow
---@param age number
---@param sx number
---@param sy number
function M.draw(view, scene, blow, age, sx, sy)
  local duration = scene.times.gather and 260 or 125
  local spell = blow.spell
  local ax, ay = scene.move.arm(scene, blow)
  ax, ay = (ax + sx) * view.cw, (ay / 2 + sy) * view.ch
  if age < -duration then
    if scene.times.gather and age + blow.at >= scene.times.gather.from then
      glow(view, spell, age < -480 and 1 or 2, ax, ay)
    end
    return
  end
  local x, y = aim.on_boss(scene, blow.x, blow.y)
  x, y = (x + sx) * view.cw, (y / 2 + sy) * view.ch
  trail(view, spell, ax, ay, x, y, 1 + age / duration)
  if age >= 0 then
    glow(view, spell, math.max(0, 3 - math.floor(age / 55)), x, y)
  end
end

return M
