-- Horizontal spans through concentric discs. The amount of work depends on the
-- number of rings and rows, even on ultrawide terminals.
local M = {}
local portal = { { 0, 4 }, { 1, 2 }, { 3, 4 }, { 4, 1 }, { 7, 3 }, { 8, 1 } }
local eclipse = { { 0, 4 }, { 1, 3 }, { 2, 2 }, { 4, 1 } }
function M.row(kind, w, h, row, cover, raw)
  local cx = w / 2
  local dy = (row - (h - 1) / 2) * 2
  local reach = math.sqrt(cx * cx + h * h)
  local radius = cover * (reach + 9)
  if kind == "eclipse" then
    cx = cx + (raw - 0.5) * w * (1 - cover)
  end
  local rings = kind == "portal" and portal or eclipse
  local runs, right = {}, {}
  local left_edge, right_edge = 0, w
  local shade = 0
  local function add(n, value)
    if n > 0 then
      table.insert(runs, { n, value })
    end
  end
  for _, ring in ipairs(rings) do
    local r = radius - ring[1]
    if r <= math.abs(dy) then
      break
    end
    local chord = math.sqrt(r * r - dy * dy)
    local left = math.max(0, math.floor(cx - chord + 0.5))
    local last = math.min(w, math.floor(cx + chord + 0.5))
    add(left - left_edge, shade)
    if right_edge > last then
      table.insert(right, { right_edge - last, shade })
    end
    left_edge, right_edge, shade = left, last, ring[2]
  end
  add(right_edge - left_edge, shade)
  for i = #right, 1, -1 do
    table.insert(runs, right[i])
  end
  return runs
end
return M
