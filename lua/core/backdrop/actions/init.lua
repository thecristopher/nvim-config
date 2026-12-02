-- Pure pieces of the backdrop: the art drawn behind the editor as an SVG, one scene per franchise
-- painted with the region's palette, quiet in the middle where the code sits and richer at the edges.
local M = {}

M.WIDTH = 2560
M.HEIGHT = 1600

local hash = function(text)
  return require("core.utils").hash(text)
end

-- a number from 0 to 1 that is the same for the same seed on every machine, the sine scatters
-- seeds that only differ in their last character, which the hash alone keeps close together
local function unit(seed)
  local value = math.sin(hash(seed) % 100000 + 0.5) * 43758.5453
  return value - math.floor(value)
end

local function header(p)
  return {
    ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'):format(
      M.WIDTH,
      M.HEIGHT,
      M.WIDTH,
      M.HEIGHT
    ),
    "<defs>",
    -- the corners sink toward crust so the scene frames the code instead of sitting under it
    '<radialGradient id="vignette" cx="50%" cy="50%" r="75%">',
    ('<stop offset="55%%" stop-color="%s" stop-opacity="0"/>'):format(p.crust),
    ('<stop offset="100%%" stop-color="%s" stop-opacity="0.85"/>'):format(p.crust),
    "</radialGradient>",
  }
end

local function footer(parts)
  parts[#parts + 1] = ('<rect width="%d" height="%d" fill="url(#vignette)"/>'):format(
    M.WIDTH,
    M.HEIGHT
  )
  parts[#parts + 1] = "</svg>"
  return table.concat(parts, "\n")
end

local function glow(id, color, opacity)
  return {
    ('<radialGradient id="%s">'):format(id),
    ('<stop offset="0%%" stop-color="%s" stop-opacity="%.2f"/>'):format(color, opacity),
    ('<stop offset="100%%" stop-color="%s" stop-opacity="0"/>'):format(color),
    "</radialGradient>",
  }
end

local function motes(parts, seed, count, color, area, brightness)
  brightness = brightness or 1
  for index = 1, count do
    local x = area.x + unit(seed .. "x" .. index) * area.w
    local y = area.y + unit(seed .. "y" .. index) * area.h
    local r = 1.5 + unit(seed .. "r" .. index) * 3
    local alpha = (0.12 + unit(seed .. "a" .. index) * 0.35) * brightness
    parts[#parts + 1] = ('<circle cx="%.0f" cy="%.0f" r="%.1f" fill="%s" fill-opacity="%.2f"/>'):format(
      x,
      y,
      r,
      color,
      alpha
    )
  end
end

-- Elden Ring: the Elden Ring's broken arcs hanging in a faint golden haze in the top right corner,
-- the Erdtree's light falling from it and a few golden motes along the right edge, all of it kept
-- out of the middle where the code sits
local function elden_ring(p, seed)
  local parts = header(p)
  vim.list_extend(parts, glow("grace", p.yellow, 0.10))
  parts[#parts + 1] = "</defs>"
  parts[#parts + 1] = ('<rect width="%d" height="%d" fill="%s"/>'):format(M.WIDTH, M.HEIGHT, p.base)
  local cx, cy = M.WIDTH * 0.88, M.HEIGHT * 0.14
  parts[#parts + 1] = ('<circle cx="%.0f" cy="%.0f" r="620" fill="url(#grace)"/>'):format(cx, cy)
  local rings =
    { { 330, 2.5, 0.12, "120 34" }, { 370, 1.2, 0.08, "60 22 200 30" }, { 415, 1, 0.05, "16 18" } }
  for _, ring in ipairs(rings) do
    parts[#parts + 1] = (
      '<circle cx="%.0f" cy="%.0f" r="%d" fill="none" stroke="%s" stroke-width="%.1f" '
      .. 'stroke-opacity="%.2f" stroke-dasharray="%s"/>'
    ):format(cx, cy, ring[1], p.yellow, ring[2], ring[3], ring[4])
  end
  for index = 1, 7 do
    local spread = (index - 4) * 70
    parts[#parts + 1] = (
      '<path d="M %.0f %.0f Q %.0f %.0f %.0f %d" fill="none" stroke="%s" stroke-width="1.2" '
      .. 'stroke-opacity="%.2f"/>'
    ):format(
      cx,
      cy + 300,
      cx + spread * 0.5,
      cy + 800,
      cx + spread * 1.2,
      M.HEIGHT,
      p.yellow,
      0.025 + 0.005 * (4 - math.abs(index - 4))
    )
  end
  motes(
    parts,
    seed,
    35,
    p.yellow,
    { x = M.WIDTH * 0.76, y = 0, w = M.WIDTH * 0.24, h = M.HEIGHT },
    0.6
  )
  return footer(parts)
end

-- Resident Evil: rain slanting over the city at night, a red emergency light bleeding in from the
-- bottom left and the grain of an old tape
local function resident_evil(p, seed)
  local parts = header(p)
  vim.list_extend(parts, glow("alarm", p.red, 0.24))
  parts[#parts + 1] =
    '<filter id="grain"><feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2"/></filter>'
  parts[#parts + 1] = "</defs>"
  parts[#parts + 1] = ('<rect width="%d" height="%d" fill="%s"/>'):format(M.WIDTH, M.HEIGHT, p.base)
  parts[#parts + 1] = ('<circle cx="%.0f" cy="%.0f" r="1100" fill="url(#alarm)"/>'):format(
    M.WIDTH * 0.08,
    M.HEIGHT * 1.02
  )
  for index = 1, 160 do
    local x = unit(seed .. "rx" .. index) * (M.WIDTH + 400) - 200
    local y = unit(seed .. "ry" .. index) * M.HEIGHT
    local length = 40 + unit(seed .. "rl" .. index) * 90
    local alpha = 0.07 + unit(seed .. "ra" .. index) * 0.1
    parts[#parts + 1] = ('<line x1="%.0f" y1="%.0f" x2="%.0f" y2="%.0f" stroke="%s" stroke-width="1.2" stroke-opacity="%.2f"/>'):format(
      x,
      y,
      x - length * 0.25,
      y + length,
      p.subtext0,
      alpha
    )
  end
  parts[#parts + 1] = ('<rect width="%d" height="%d" filter="url(#grain)" opacity="0.05"/>'):format(
    M.WIDTH,
    M.HEIGHT
  )
  return footer(parts)
end

-- Elizabeth: the stage between shows. Velvet curtains fold at both sides in the region's colors and
-- the floor keeps a faint glow at the right edge, the middle where the code sits stays plain
local function elizabeth(p)
  local parts = header(p)
  vim.list_extend(parts, glow("floor", p.pink, 0.06))
  parts[#parts + 1] = "</defs>"
  parts[#parts + 1] = ('<rect width="%d" height="%d" fill="%s"/>'):format(M.WIDTH, M.HEIGHT, p.base)
  parts[#parts + 1] = ('<ellipse cx="%.0f" cy="%d" rx="560" ry="160" fill="url(#floor)"/>'):format(
    M.WIDTH * 0.86,
    M.HEIGHT
  )
  local folds = 6
  for side = 0, 1 do
    for index = 1, folds do
      local width = 46
      local x = side == 0 and (index - 1) * width or M.WIDTH - index * width
      local color = index % 2 == 0 and p.mauve or p.pink
      parts[#parts + 1] = ('<rect x="%.0f" y="0" width="%d" height="%d" fill="%s" fill-opacity="%.2f"/>'):format(
        x,
        width,
        M.HEIGHT,
        color,
        0.03 + 0.03 * (folds - index) / folds
      )
    end
  end
  return footer(parts)
end

M.SCENES = { elden_ring = elden_ring, resident_evil = resident_evil, elizabeth = elizabeth }

--- The backdrop of a franchise painted with a palette, nil when the franchise has no scene.
---@param franchise string franchise name
---@param palette table<string, string> the region's colors
---@return string|nil svg
function M.svg(franchise, palette)
  local scene = M.SCENES[franchise]
  if not scene then
    return nil
  end
  return scene(palette, franchise)
end

--- The file a backdrop renders to, named after what it shows so a new palette renders a new one.
---@param franchise string
---@param region string
---@param svg string
---@return string file name
function M.file_name(franchise, region, svg)
  local safe = region:lower():gsub("[^%w]+", "_")
  return ("%s_%s_%08x.png"):format(franchise, safe, hash(svg))
end

return M
