-- How each open world crosses into a project: Shar's moon for Shadowheart, the grace for Aelith and a
-- stepping disc for Magik. Every crossing answers one cell at a time with how lit it is and what floats
-- in it, nil where the page still shows. Pure math only, rows count twice so circles stay round.
local ease = require("yggdrasil.motion.actions")
local noise = require("yggdrasil.opening.actions.kit").noise

local M = {}

-- the share of the pause its light takes to bloom around the name, and to go out again
local BLOOM, DIM = 0.35, 0.8
-- how much of the way in the disc spends opening on the floor before it rises
local SPREAD = 0.35

---@alias CrossingCell fun(x: number, y: number): (shade: integer|nil, glyph: string|nil)

---@class CrossingView
---@field width integer
---@field height integer
---@field phase "in"|"held"|"out"
---@field t number how far into the phase, from 0 to 1
---@field raw number progress of the whole crossing, from 0 to 1

-- the shade of a light that runs out with distance, 1 where it no longer reaches
local function fall(far, reach)
  if far < 0 or far > reach[3] then
    return 1
  end
  return far <= reach[1] and 4 or far <= reach[2] and 3 or 2
end

local function bloom(view)
  if view.phase ~= "held" then
    return 0
  end
  local opened = ease.ease("out_cubic", math.min(1, view.t / BLOOM))
  local gone = ease.ease("in_cubic", math.max(0, (view.t - DIM) / (1 - DIM)))
  return opened * (1 - gone)
end

-- one shade down while the light blooms or goes out
local function dimmed(shade, light)
  return light > 0.7 and shade or math.max(1, shade - 1)
end

local function center(view)
  return view.width / 2, view.height
end

--- Shar's moon slides over the page from the right, its rim of silver first, holds the light behind it
--- in a ring around the name and leaves on the other side.
---@param view CrossingView
---@return CrossingCell
function M.eclipse(view)
  local cx, cy = center(view)
  local whole = math.sqrt(cx * cx + cy * cy) + 2
  local away = view.phase == "in" and 1 - ease.ease("in_out_sine", view.t)
    or view.phase == "out" and -ease.ease("in_out_sine", view.t)
    or 0
  local radius = whole * (1 - 0.35 * math.abs(away))
  local moon = cx + away * (cx + radius)
  local light = bloom(view)
  local ring = view.height * 0.74 * (0.75 + 0.25 * light)
  return function(x, y)
    local dx, dy = x - moon, y - cy
    local inside = radius - math.sqrt(dx * dx + dy * dy)
    if inside <= 0 then
      return nil
    end
    if light > 0.05 then
      local far = math.sqrt((x - cx) ^ 2 + dy * dy) - ring
      -- the corona burns longer in some directions than in others
      local flare = 1 + 1.6 * noise(math.floor(math.atan2(dy, x - cx) * 9), 3)
      local shade = fall(far, { 1.1, 1.1 + flare, 1.1 + flare * 3 })
      if shade > 1 then
        return dimmed(shade, light)
      end
    end
    local rim = view.phase ~= "held" and fall(inside, { 1.4, 3, 6 }) or 1
    if rim > 1 then
      return rim
    end
    local star = noise(x, y)
    return 1, star > 0.985 and (star > 0.996 and "•" or "·") or nil
  end
end

-- how late the light is on each column, so its edge is a line of flames and never a curtain
local function lag(x, view)
  local wave = math.sin(x * 0.11 + view.raw * 9) + math.sin(x * 0.037 - view.raw * 5)
  return (wave + 2) / 4 * view.height * 0.5 + noise(x, 1) * 5
end

--- The grace rises from the ground in tongues of gold, stands behind the name as the ray that shows
--- the way and lifts off the page, its motes going up all along.
---@param view CrossingView
---@return CrossingCell
function M.grace(view)
  local cx, tall = view.width / 2, view.height * 2
  local travel = tall + view.height * 0.5 + 5
  local front = travel * ease.ease("in_out_sine", view.phase == "held" and 0 or view.t)
  local light = bloom(view)
  local drift = math.floor(view.raw * 46)
  return function(x, y)
    local up = tall - y
    local edge = nil
    if view.phase ~= "held" then
      local reached = front - lag(x, view)
      edge = view.phase == "in" and reached - up or up - reached
      if edge <= 0 then
        return nil
      end
    end
    if light > 0.05 then
      -- the ray widens where it touches the ground
      local ray = (1.5 + 9 * (y / tall) ^ 4) * light
      local shade = fall(math.abs(x - cx), { ray * 0.4, ray, ray * 2.4 })
      if shade > 1 then
        return dimmed(shade, light)
      end
    end
    local shade = edge and fall(edge, { 2, 5, 11 }) or 1
    local mote = noise(x, math.floor(y / 2) + drift)
    return shade, shade < 3 and mote > 0.975 and (mote > 0.992 and "✦" or "·") or nil
  end
end

-- the disc seen from above: its rim, the runes ticked around it and Limbo turning inside
local function disc_shade(far, angle, turn)
  if far > 0.92 then
    return 4
  end
  if far > 0.74 then
    return (angle * 14 / math.pi + turn * 6) % 1 > 0.45 and 3 or 1
  end
  if far > 0.68 then
    return 3
  end
  return (angle * 5 / (2 * math.pi) + math.log(far + 0.08) * 0.9 - turn) % 1 > 0.6 and 2 or 1
end

--- A stepping disc opens on the floor, rises through the page and leaves Limbo under it. It hangs
--- around the name while the next project comes, and sinks back to let you out.
---@param view CrossingView
---@return CrossingCell
function M.disc(view)
  local cx, cy = center(view)
  local tall = view.height * 2
  local step = view.phase == "in" and view.t or view.phase == "out" and 1 - view.t or 1
  local spread = ease.ease("out_cubic", math.min(1, step / SPREAD))
  local risen = ease.ease("in_out_sine", math.max(0, (step - SPREAD) / (1 - SPREAD)))
  local wide = (cx + 4) * 1.12 * spread
  local deep = wide * 0.2
  local floor_y = tall - (tall + deep + 2) * risen
  local light, turn = bloom(view), view.raw * 1.6
  local circle = view.height * 0.8 * (0.6 + 0.4 * light)
  local drift = math.floor(view.raw * 30)
  return function(x, y)
    local dx = x - cx
    if view.phase ~= "held" then
      if wide < 1 or math.abs(dx) >= wide then
        return nil
      end
      local dy = y - floor_y
      local far = math.sqrt((dx / wide) ^ 2 + (dy / deep) ^ 2)
      if far < 1 then
        return disc_shade(far, math.atan2(dy / deep, dx / wide), turn)
      end
      if dy < 0 then
        return nil
      end
    elseif light > 0.05 then
      local dy = y - cy
      local far = math.sqrt(dx * dx + dy * dy) / circle
      -- only its rim and its runes, the name needs the dark in the middle
      if far < 1 and far > 0.68 then
        return dimmed(disc_shade(far, math.atan2(dy, dx), turn), light)
      end
    end
    local ember = noise(x, math.floor(y / 2) + drift)
    return 1, ember > 0.98 and (ember > 0.994 and "•" or "·") or nil
  end
end

--- Reads one row of a crossing as runs of `{ columns, shade, glyph? }`, left to right, 0 is open.
---@param cell CrossingCell
---@param width integer
---@param row integer from 0
---@return { [1]: integer, [2]: integer, [3]: string? }[]
function M.runs(cell, width, row)
  local runs, last = {}, nil
  local y = row * 2 + 1
  for col = 0, width - 1 do
    local shade, glyph = cell(col + 0.5, y)
    shade = shade or 0
    if last and last[2] == shade and not glyph and not last[3] then
      last[1] = last[1] + 1
    else
      last = { 1, shade, glyph }
      runs[#runs + 1] = last
    end
  end
  return runs
end

return M
