-- The blade, the text and the painted halves share one cut in doubled rows.
local ease = require("yggdrasil.motion.actions")
local M = {}

--- Place two sites whose perpendicular bisector is the sword stroke.
---@param scene BattleScene
---@return table[]
function M.seeds(scene)
  local angle = assert(scene.move.cut)
  local dx, dy = math.sin(angle), -math.cos(angle)
  local heart = scene.heart
  return {
    { x = heart.x + dx, y = heart.y + dy, side = 1 },
    { x = heart.x - dx, y = heart.y - dy, side = -1 },
  }
end

--- Return the upper half's travel in columns and whole rows.
---@param scene BattleScene
---@param seconds number
---@return integer, integer
function M.slide(scene, seconds)
  local angle = assert(scene.move.cut)
  local distance = ease.ease("in_cubic", math.min(1, seconds / 1.1)) * scene.columns * 1.1
    + seconds * scene.lines * 0.25
  local cos, sin = math.cos(angle), math.sin(angle)
  return math.floor((cos * 0.8 + sin * 0.6) * distance + 0.5),
    math.floor((sin * 0.8 - cos * 0.6) * distance / 2 + 0.5)
end

return M
