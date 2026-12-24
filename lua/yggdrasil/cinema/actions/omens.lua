-- Each wind moves both the glass and the painted fragments after the kick.
local M = {}
local sin, cos = math.sin, math.cos

local winds = {
  margit = function(x, y)
    return x * 0.9, y - 19
  end,
  godrick = function(x, y)
    return x - y * 0.42, y + x * 0.26
  end,
  radahn = function(x, y)
    return x * 1.32, y - 43
  end,
  godfrey = function(x, y)
    return x * 1.48, y * 0.55 + 14
  end,
}

function M.scatter(effect, shard)
  shard.turn = 0
  if winds[effect] then
    shard.vx, shard.vy = winds[effect](shard.vx, shard.vy)
  end
end

-- Coordinates relative to the middle of the portrait, in native pixels.
local paths = {
  margit = function(t, a)
    return 460 * sin(a) + 36 * sin(7 * t + a), 470 - 940 * t
  end,
  godrick = function(t, a)
    return (300 + 210 * t) * cos(a + 6 * t), 245 * sin(a + 6 * t) + 200 - 530 * t
  end,
  radahn = function(t, a)
    return 480 * cos(a) - 280 * (t - 0.5), 950 * t - 475
  end,
  godfrey = function(t, a)
    return (90 + 425 * t) * cos(a), 260 + 150 * sin(a) - 320 * math.sin(t * math.pi)
  end,
}

function M.spark(effect, index, clock, awake)
  local t = (index * 0.618 + clock / (awake and 1100 or 3000)) % 1
  local path = paths[effect]
  if path then
    return path(t, index * 2.4)
  end
  local angle = index * 2.4 + t * math.pi * 2
  return (440 + 40 * sin(index)) * cos(angle), 440 * sin(angle)
end

return M
