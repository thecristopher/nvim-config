-- The PNG is packed ahead of time so no decoder runs during the fight.
local M = {}
local cache = {}
local size = 128

--- Read one square RGBA sprite, or keep the lore drawing when it is missing.
---@param path string
---@return string?
function M.load(path)
  if cache[path] then
    return cache[path]
  end
  local file = vim.api.nvim_get_runtime_file(path, false)[1]
  local handle = file and io.open(file, "rb")
  if not handle then
    return
  end
  local bytes = size * size * 4
  local data = handle:read(bytes + 1)
  handle:close()
  if data and #data == bytes then
    cache[path] = data
    return data
  end
end

local function sample(data, x, y)
  if x < 0 or x >= size or y < 0 or y >= size then
    return
  end
  local index = 4 * (math.floor(y) * size + math.floor(x)) + 1
  local r, g, b, a = data:byte(index, index + 3)
  if a > 127 then
    return r * 65536 + g * 256 + b
  end
end

local function scan(data, cells, spot, line, y, width)
  local left = math.floor((spot.x - width) / 2)
  for column = math.max(0, left), math.min(spot.columns - 1, left + width - 1) do
    local x = (column - left + 0.5) * size / width
    local top = sample(data, x, y)
    local bottom = sample(data, x, y + size / width)
    if top or bottom then
      cells[line * spot.columns + column] = { "▀", { top, bottom }, 1, true }
    end
  end
end

--- Share the pane with the original cracks, recoil and flying shards.
---@param data string
---@param spot table
---@param elapsed number
---@return table
function M.draw(data, spot, elapsed)
  local cells = {}
  local phase = elapsed * math.pi / 1100
  local width = math.max(1, math.min(spot.columns, math.floor(spot.lines * 1.57)))
  local origin = spot.y / 4 + 0.95 * math.cos(phase)
  for line = 0, spot.lines - 1 do
    local y = (2 * (line - origin) + 0.5) * size / width
    scan(data, cells, spot, line, y, width)
  end
  -- Embers drift up from the amber, independently of the rise and recoil.
  for i = 1, 24 do
    local age = (elapsed / 1450 + i * 0.618) % 1
    local x = math.floor(spot.x / 2 + width * (0.18 + math.sin(i * 19 + phase) * age * 0.24))
    local y = math.floor(origin + width * (0.21 - age * 0.24))
    local key = y * spot.columns + x
    if x >= 0 and x < spot.columns and y >= 0 and y < spot.lines and not cells[key] then
      cells[key] = { i % 4 == 0 and "✦" or "·", "amber", math.sin(age * math.pi), true }
    end
  end
  return cells
end

return M
