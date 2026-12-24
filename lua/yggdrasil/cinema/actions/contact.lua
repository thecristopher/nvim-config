-- The torso stays inside these bounds throughout each loop. Coordinates are in
-- the native pose, independent of the number of rows Ghostty happens to show.
local M = {}
local bounds = {
  imp = { x = 517, y = 426, dx = 2.7, dy = 3 },
  mephisto = { x = 480, y = 380, dx = 6, dy = 5 },
  sym = { x = 480, y = 335, dx = 5, dy = 5 },
  nastirh = { x = 490, y = 375, dx = 5, dy = 5 },
  belasco = { x = 449, y = 340, dx = 4, dy = 4 },
  viconia = { x = 580, y = 371, dx = 3.5, dy = 4 },
  ketheric = { x = 450, y = 295, dx = 5, dy = 5 },
  balthazar = { x = 513, y = 357, dx = 5, dy = 4 },
  dror = { x = 477, y = 355, dx = 3.5, dy = 4 },
  ethel = { x = 490, y = 364, dx = 4, dy = 4 },
  margit = { x = 578, y = 416, dx = 6, dy = 6 },
  godrick = { x = 475, y = 410, dx = 7, dy = 6 },
  radahn = { x = 472, y = 390, dx = 7, dy = 7 },
  godfrey = { x = 536, y = 420, dx = 5, dy = 5 },
  rennala = { x = 834, y = 695, dx = 7, dy = 6 },
}

-- All the marks stay on the same pane between commits and the final kick.
-- Battle coordinates are columns and half rows.
local function project(effect, left, top, sx, sy)
  local body = bounds[effect or "rennala"]
  return {
    x = left + body.x * sx,
    y = top + body.y * sy,
    dx = body.dx * sx,
    dy = body.dy * sy,
  }
end

function M.native(view, effect)
  local width = effect and 960 or 1254
  local x = math.min((view.w - width) / 2, view.w - (effect and 960 or 1430))
  local y = (view.h * 0.88 - width) / 2
  return project(effect, x / view.cw, y * 2 / view.ch, 1 / view.cw, 2 / view.ch)
end

function M.cells(columns, lines, effect)
  local width = math.min(columns, math.floor(lines * 1.57))
  local scale = width / (effect and 960 or 1254)
  return project(effect, math.floor((columns - width) / 2), lines * 0.2, scale, scale)
end

return M
