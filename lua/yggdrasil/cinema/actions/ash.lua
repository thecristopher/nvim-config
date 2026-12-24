-- Reuse the exact pose on screen. Each tile dissolves as the wave passes its centre.
local graphics = require("yggdrasil.cinema.ghostty")
local M = {}
local TILE = 80
local sprite = require("yggdrasil.cinema.sprite")

--- Collect source rectangles once, before the fight.
---@param scene BattleScene
---@param x number
---@param y number
---@param sheet string
---@param rect number[]
function M.prepare(scene, x, y, sheet, rect)
  local view = assert(scene.layers)
  view.ash = {}
  local mask = sprite.load(scene.figure.sprite)
  for dy = 0, rect[4] - TILE, TILE do
    for dx = 0, rect[3] - TILE, TILE do
      local cx = (x + dx + TILE / 2) / view.cw
      local cy = (y + dy + TILE / 2) * 2 / view.ch
      local col = math.floor((dx + TILE / 2) * 128 / rect[3])
      local row = math.floor((dy + TILE / 2) * 128 / rect[4])
      local age, _, _, _, loose = scene.move.wave(scene, cx, cy, 0)
      table.insert(view.ash, {
        sheet = sheet,
        x = x + dx,
        y = y + dy,
        u = rect[1] + dx,
        v = rect[2] + dy,
        start = -age,
        wind = loose,
        visible = not mask or mask:byte((row * 128 + col) * 4 + 4) > 127,
      })
    end
  end
end

--- Carry silver sparks up from each vanishing patch.
---@param view table
---@param seconds number
---@param sx number
---@param sy number
function M.draw(view, seconds, sx, sy)
  for _, tile in ipairs(view.ash) do
    local age = seconds - tile.start
    local x, y = tile.x + sx * view.cw, tile.y + sy * view.ch
    if age < 0.12 then
      local trim = math.max(0, math.floor(age * TILE / 0.24))
      local size = TILE - 2 * trim
      graphics.crop(
        view,
        tile.sheet,
        -1,
        x + trim,
        y + trim,
        { tile.u + trim, tile.v + trim, size, size }
      )
    elseif tile.visible and age < 0.75 then
      local t = age / 0.75
      x = x + 16 + (tile.wind - 0.5) * 230 * t
      y = y + 16 - (125 + 330 * tile.wind) * t * t
      local trim = math.floor(23 * t)
      graphics.crop(
        view,
        "star",
        -1,
        x + trim,
        y + trim,
        { trim, trim, 48 - 2 * trim, 48 - 2 * trim }
      )
    end
  end
end

return M
