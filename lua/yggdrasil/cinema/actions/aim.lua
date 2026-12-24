-- Where things are on a battle's screen, and the shapes more than one move is drawn with. Columns are
-- cells and rows count twice, so distances stay round. Pure logic only.
local canvas = require("yggdrasil.opening.actions.canvas")
local ease = require("yggdrasil.motion.actions")

local M = {}

-- ms a blow stays drawn, and what it takes to arrive
M.BURST, M.SWING = 210, 90

--- A point of the figure on the screen.
---@param scene BattleScene
---@param x number units of the figure
---@param y number
---@return number, number columns and doubled rows
function M.on_boss(scene, x, y)
  local target = scene.target
  if target then
    return target.x + x * target.dx, target.y + (y - 45) * target.dy
  end
  return scene.columns / 2 + x * scene.scale / 2, (scene.top + y * scene.scale) / 2
end

--- A disc of light.
---@param layer OpeningCanvas
---@param x number columns
---@param y number doubled rows
---@param radius number dots
---@param shade number
function M.disc(layer, x, y, radius, shade)
  local at = { x * 2, y * 2 }
  canvas.line(layer, at, at, radius, shade)
end

--- Sparks that fall into a point from every side.
---@param layer OpeningCanvas
---@param x number columns
---@param y number doubled rows
---@param near number dots from the middle where they vanish
---@param far number dots they come from
---@param share number how bright they are
---@param elapsed number
function M.sparks(layer, x, y, near, far, share, elapsed)
  local noise = require("yggdrasil.opening.actions.kit").noise
  for spark = 1, 18 do
    local left = 1 - (elapsed / 260 + noise(spark, 5)) % 1
    local angle = spark * 2.39996
    local out = near + left * far
    local cos, sin = math.cos(angle), math.sin(angle)
    canvas.line(
      layer,
      { x * 2 + cos * out, y * 2 + sin * out },
      { x * 2 + cos * (out + 4 * left), y * 2 + sin * (out + 4 * left) },
      0.5,
      share * (1 - left * 0.7)
    )
  end
end

--- A star that opens where a blow lands and burns out.
---@param layer OpeningCanvas
---@param scene BattleScene
---@param blow BattleBlow
---@param age number ms since it landed
function M.burst(layer, scene, blow, age)
  if age < 0 or age >= M.BURST then
    return
  end
  local x, y = M.on_boss(scene, blow.x, blow.y)
  local open, large = ease.ease("out_cubic", age / M.BURST), scene.lines * blow.size
  for ray = 1, 12 do
    local angle = ray * math.pi / 6 + blow.x
    local long = large * (ray % 2 == 0 and 0.95 or 0.55) * (0.35 + 0.65 * open)
    local cos, sin = math.cos(angle), math.sin(angle)
    canvas.line(
      layer,
      { x * 2 + cos * long * open, y * 2 + sin * long * open },
      { x * 2 + cos * long, y * 2 + sin * long },
      open < 0.5 and 1.5 or 0.5,
      1 - open * 0.6
    )
  end
  if age < 70 then
    M.disc(layer, x, y, large * 0.16, 1)
  end
end

return M
