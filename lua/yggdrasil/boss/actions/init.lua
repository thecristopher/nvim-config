-- Boss fights other modules stage (a new branch, merge conflicts, the last level of a drill): who
-- guards each region (from the franchise) and how the health bar, the stalker's hall or the scene's
-- hearts look at any moment. Times are milliseconds.
local ease = require("yggdrasil.motion.actions")

local M = {}

M.ENTRANCE_MS = 700
M.CHIP_HOLD_MS = 500
M.CHIP_MS = 600
M.DAMAGE_LINGER_MS = 900
M.HEIGHT = 2
M.MAX_WIDTH = 80
-- a fleeting fight stays on screen this long after its hit settles, then walks off until the next
M.LINGER_MS = 3000

--- Returns the boss guarding a region, the first region's boss when it has none.
---@param region string|nil region name
---@return string
function M.boss_for(region)
  local lore = require("yggdrasil.franchise").current()
  return lore.bosses[region] or lore.bosses[lore.regions[1].name]
end

--- Returns how much health the boss has left, as a fraction of the worst moment of the fight.
---@param left integer hits the boss still takes before it falls
---@param peak integer most hits it had to take during the fight
---@return number from 0 to 1
function M.health(left, peak)
  if not peak or peak <= 0 then
    return 0
  end
  return math.max(0, math.min(1, left / peak))
end

--- Returns the bar width for an editor this many columns wide.
---@param columns integer
---@return integer
function M.width(columns)
  return math.max(20, math.min(M.MAX_WIDTH, math.floor(columns * 0.55)))
end

local function cells(width, fraction)
  return math.floor(width * math.max(0, math.min(1, fraction)) + 0.5)
end

--- Splits the bar into health left, the gold chip of damage just taken, and what is already gone.
---@param width integer bar width in cells
---@param health number fraction still standing
---@param chip number fraction the gold chip still reaches
---@return { fill: integer, chip: integer, empty: integer }
function M.segments(width, health, chip)
  local filled = cells(width, health)
  local chipped = math.max(filled, cells(width, chip))
  return { fill = filled, chip = chipped - filled, empty = width - chipped }
end

--- Returns where the gold chip reaches: it holds for a beat, then drains down to the new health.
---@param from number health before the hit
---@param to number health after the hit
---@param since_hit number milliseconds since the hit
---@return number
function M.chip_at(from, to, since_hit)
  if to >= from then
    return to
  end
  local drained = ease.ease("in_out_sine", ease.progress(since_hit - M.CHIP_HOLD_MS, M.CHIP_MS))
  return from - (from - to) * drained
end

--- Returns what the bar shows at a moment: health filled, chip reach, and the damage number.
---@param fight { health: number, entered_at: number, hit_at: number|nil, chip_from: number|nil, damage: integer|nil }
---@param now number
---@return { fill: number, chip: number, damage: integer|nil }
function M.frame(fight, now)
  local entrance = ease.ease("out_cubic", ease.progress(now - fight.entered_at, M.ENTRANCE_MS))
  local fill = fight.health * entrance
  if not fight.hit_at then
    return { fill = fill, chip = fill }
  end

  local since_hit = now - fight.hit_at
  local chip = M.chip_at(fight.chip_from or fight.health, fight.health, since_hit)
  local showing = since_hit < M.CHIP_HOLD_MS + M.CHIP_MS + M.DAMAGE_LINGER_MS
  return { fill = fill, chip = math.max(fill, chip), damage = showing and fight.damage or nil }
end

--- Returns how long a hit keeps the bar moving, so the animation knows when to stop.
---@return integer
function M.hit_duration()
  return M.CHIP_HOLD_MS + M.CHIP_MS + M.DAMAGE_LINGER_MS
end

local function spread(left, right, width)
  local gap = math.max(1, width - vim.api.nvim_strwidth(left) - vim.api.nvim_strwidth(right))
  return left .. (" "):rep(gap) .. right
end

--- Builds the line above the bar: the boss name on the left, fresh damage on the right.
---@param name string
---@param damage integer|nil
---@param width integer
---@return string
function M.header(name, damage, width)
  return spread(name, (damage and damage > 0) and tostring(damage) or "", width)
end

-- the stalker -----------------------------------------------------------------------------
-- In worlds where the boss hunts you, it walks closer the longer the fight goes on, and every
-- hit pushes it back down the hall.

M.APPROACH_MS = 45000

M.FOOTSTEPS = {
  { below = 0.34, text = "distant footsteps" },
  { below = 0.67, text = "footsteps..." },
  { below = math.huge, text = "right behind you" },
}

--- Returns how close the stalker is: the hits left decide how far it can come, time brings it there.
---@param left integer hits it still takes
---@param peak integer most hits it had to take during the hunt
---@param hunting_ms number milliseconds since it started the hunt
---@return number from 0 (far away) to 1 (on top of you)
function M.closeness(left, peak, hunting_ms)
  local pace = 0.35 + 0.65 * ease.progress(hunting_ms, M.APPROACH_MS)
  return M.health(left, peak) * pace
end

--- Returns what you hear at a given closeness.
---@param closeness number from M.closeness
---@return string
function M.footsteps(closeness)
  for _, step in ipairs(M.FOOTSTEPS) do
    if closeness < step.below then
      return step.text
    end
  end
  return M.FOOTSTEPS[#M.FOOTSTEPS].text
end

--- Builds the line above the hall: the stalker's name on the left, its footsteps on the right.
---@param name string
---@param closeness number
---@param width integer
---@return string
function M.stalker_header(name, closeness, width)
  return spread(name, M.footsteps(closeness), width)
end

--- Splits the hall between you on the left edge and the stalker walking in from the right.
---@param width integer hall width in cells, you and the stalker included
---@param closeness number from 0 to 1
---@return { near: integer, far: integer } cells between you and it, and behind it
function M.hall(width, closeness)
  local walk = width - 2
  local near = math.floor((1 - math.max(0, math.min(1, closeness))) * walk + 0.5)
  return { near = near, far = walk - near }
end

-- the scene ------------------------------------------------------------------------------
-- In worlds where the boss is a villain stealing the scene, every hit still owed is a broken heart
-- on the stage. Each hit mends one, it glows as it heals, and the villain loses the crowd line by line.

M.HEARTS = { broken = "󰋔", mended = "󰋑" }
-- every heart takes its glyph and a space, so a long fight shares each heart among several hits
M.HEART_CELLS = 2

M.SCENE_LINES = {
  { below = 0.34, text = "exit stage left" },
  { below = 0.67, text = "losing the crowd" },
  { below = math.huge, text = "steals the spotlight" },
}

--- Counts the hearts on the stage and how many of them are mended.
---@param left integer hits still owed
---@param peak integer most hits owed during the fight
---@param width integer cells the row of hearts may take
---@return { total: integer, mended: integer }
function M.hearts(left, peak, width)
  local total = math.max(1, math.min(peak, math.floor(width / M.HEART_CELLS)))
  local broken = math.ceil(M.health(left, peak) * total)
  return { total = total, mended = total - broken }
end

--- Returns how many hearts appear while the villain walks on, one after another.
---@param total integer
---@param since_entrance number milliseconds since the fight began
---@return integer
function M.hearts_shown(total, since_entrance)
  return math.ceil(total * ease.progress(since_entrance, M.ENTRANCE_MS))
end

--- Returns how bright the hearts mended by the last hits still glow, fading as the hit settles.
---@param since_hit number|nil milliseconds since the last hit, nil when nothing was mended yet
---@return number from 0 to 1
function M.mend_glow(since_hit)
  if not since_hit then
    return 0
  end
  return 1 - ease.ease("in_out_sine", ease.progress(since_hit, M.hit_duration()))
end

--- Builds the row of hearts: the mended ones first, the freshest of them glowing, then the broken.
---@param hearts { total: integer, mended: integer }
---@param fresh integer hearts mended by the last hits
---@param shown integer hearts on the stage so far
---@return { glyph: string, state: "mended"|"fresh"|"broken" }[]
function M.heart_row(hearts, fresh, shown)
  local row = {}
  for index = 1, math.min(shown, hearts.total) do
    local mended = index <= hearts.mended
    local state = mended and (index > hearts.mended - fresh and "fresh" or "mended") or "broken"
    table.insert(row, { glyph = mended and M.HEARTS.mended or M.HEARTS.broken, state = state })
  end
  return row
end

--- Builds the line above the stage: the villain on the left, what the scene says on the right.
---@param name string
---@param health number fraction of broken hearts left
---@param width integer
---@return string
function M.scene_header(name, health, width)
  for _, line in ipairs(M.SCENE_LINES) do
    if health < line.below then
      return spread(name, line.text, width)
    end
  end
  return spread(name, M.SCENE_LINES[#M.SCENE_LINES].text, width)
end

--- Picks the editor row for the bar: just above the statusline, or the top while the cursor is down there.
---@param opts { lines: integer, cmdheight: integer, statusline: integer, cursor_row: integer, top: integer }
---@return integer zero based editor row
function M.placement(opts)
  local bottom = opts.lines - opts.cmdheight - opts.statusline - M.HEIGHT
  if opts.cursor_row >= bottom then
    return opts.top
  end
  return bottom
end

return M
