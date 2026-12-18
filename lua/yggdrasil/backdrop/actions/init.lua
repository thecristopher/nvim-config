-- Pure pieces of the backdrop: the art drawn behind the editor as an SVG, a scene per franchise and
-- one for each character whose skin names its own (`terminal.backdrop`), painted with the region's
-- palette, quiet in the middle where the code sits and richer at the edges.
local M = {}

M.WIDTH = 2560
M.HEIGHT = 1600

local hash = function(text)
  return require("yggdrasil.utils").hash(text)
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

local function add(parts, text, ...)
  parts[#parts + 1] = select("#", ...) > 0 and text:format(...) or text
end

local function begin(p, defs)
  local parts = header(p)
  vim.list_extend(parts, defs or {})
  add(parts, "</defs>")
  add(parts, '<rect width="%d" height="%d" fill="%s"/>', M.WIDTH, M.HEIGHT, p.base)
  return parts
end

local function glow_at(parts, id, x, y, r)
  add(parts, '<circle cx="%.0f" cy="%.0f" r="%.0f" fill="url(#%s)"/>', x, y, r, id)
end

-- small tilted ellipses scattered over an area: petals, feathers or blossoms
local function leaves(parts, seed, count, color, area, shape)
  for index = 1, count do
    local x = area.x + unit(seed .. "lx" .. index) * area.w
    local y = area.y + unit(seed .. "ly" .. index) * area.h
    local angle = unit(seed .. "lt" .. index) * 180
    local scale = 0.6 + unit(seed .. "ls" .. index) * 0.8
    add(
      parts,
      '<ellipse cx="%.0f" cy="%.0f" rx="%.1f" ry="%.1f" transform="rotate(%.0f %.0f %.0f)" '
        .. 'fill="%s" fill-opacity="%.2f"%s/>',
      x,
      y,
      shape.rx * scale,
      shape.ry * scale,
      angle,
      x,
      y,
      color,
      shape.alpha * (0.5 + unit(seed .. "la" .. index) * 0.5),
      shape.stroke
          and (' stroke="%s" stroke-opacity="%.2f" stroke-width="1.2"'):format(
            shape.stroke,
            shape.alpha * 1.6
          )
        or ""
    )
  end
end

local function ring(parts, x, y, r, color, width, alpha, dash)
  add(
    parts,
    '<circle cx="%.0f" cy="%.0f" r="%.0f" fill="none" stroke="%s" stroke-width="%.1f" '
      .. 'stroke-opacity="%.2f"%s/>',
    x,
    y,
    r,
    color,
    width,
    alpha,
    dash and (' stroke-dasharray="%s"'):format(dash) or ""
  )
end

-- the right edge, the band every scene keeps its life in
local function right_edge(share)
  return { x = M.WIDTH * (1 - share), y = 0, w = M.WIDTH * share, h = M.HEIGHT }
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
  for _, circle in ipairs(rings) do
    parts[#parts + 1] = (
      '<circle cx="%.0f" cy="%.0f" r="%d" fill="none" stroke="%s" stroke-width="%.1f" '
      .. 'stroke-opacity="%.2f" stroke-dasharray="%s"/>'
    ):format(cx, cy, circle[1], p.yellow, circle[2], circle[3], circle[4])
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

-- Malenia: the scarlet rot in bloom, a red haze rising from the bottom right corner where the
-- flowers open, and their petals drifting down the right edge
local function haligtree(p, seed)
  local parts = begin(p, glow("rot", p.red, 0.13))
  glow_at(parts, "rot", M.WIDTH * 0.92, M.HEIGHT * 0.95, 700)
  for index = 1, 7 do
    local x = M.WIDTH * (0.80 + unit(seed .. "fx" .. index) * 0.19)
    local y = M.HEIGHT * (0.80 + unit(seed .. "fy" .. index) * 0.18)
    local size = 26 + unit(seed .. "fs" .. index) * 30
    for petal = 0, 4 do
      local angle = petal * 72 + unit(seed .. "fa" .. index) * 72
      add(
        parts,
        '<ellipse cx="%.0f" cy="%.0f" rx="%.1f" ry="%.1f" transform="rotate(%.0f %.0f %.0f)" '
          .. 'fill="%s" fill-opacity="0.13"/>',
        x,
        y - size * 0.55,
        size * 0.32,
        size * 0.6,
        angle,
        x,
        y,
        p.red
      )
    end
    add(
      parts,
      '<circle cx="%.0f" cy="%.0f" r="%.1f" fill="%s" fill-opacity="0.18"/>',
      x,
      y,
      size * 0.18,
      p.yellow
    )
  end
  leaves(parts, seed, 40, p.red, right_edge(0.22), { rx = 9, ry = 4, alpha = 0.22 })
  return footer(parts)
end

-- Ranni: the night over the academy, her cold moon hanging in the top right corner inside a ring of
-- glintstone light, and the stars along the right edge and the top
local function raya_lucaria(p, seed)
  local parts = begin(p, glow("moon", p.blue, 0.12))
  local cx, cy = M.WIDTH * 0.86, M.HEIGHT * 0.17
  glow_at(parts, "moon", cx, cy, 620)
  add(
    parts,
    '<circle cx="%.0f" cy="%.0f" r="170" fill="%s" fill-opacity="0.07"/>',
    cx,
    cy,
    p.lavender
  )
  ring(parts, cx, cy, 170, p.lavender, 2, 0.14)
  ring(parts, cx, cy, 240, p.blue, 1, 0.07, "4 14")
  motes(parts, seed, 50, p.text, right_edge(0.3), 0.55)
  motes(parts, seed .. "top", 30, p.blue, { x = 0, y = 0, w = M.WIDTH, h = M.HEIGHT * 0.12 }, 0.5)
  return footer(parts)
end

-- Maliketh: Farum Azula crumbling in the storm, broken arches floating at the right edge, a bolt of
-- the ancient dragons' lightning and the black flame smouldering below
local function farum_azula(p, seed)
  local parts = begin(p, glow("flame", p.mauve, 0.10))
  glow_at(parts, "flame", M.WIDTH * 0.9, M.HEIGHT * 1.0, 650)
  for index = 1, 4 do
    local x = M.WIDTH * (0.80 + unit(seed .. "ax" .. index) * 0.16)
    local y = M.HEIGHT * (0.15 + unit(seed .. "ay" .. index) * 0.6)
    local w = 60 + unit(seed .. "aw" .. index) * 70
    local h = w * 1.4
    add(
      parts,
      '<path d="M %.0f %.0f L %.0f %.0f A %.0f %.0f 0 0 1 %.0f %.0f L %.0f %.0f L %.0f %.0f L %.0f %.0f '
        .. 'A %.0f %.0f 0 0 0 %.0f %.0f L %.0f %.0f Z" fill="%s" fill-opacity="0.30"/>',
      x,
      y + h,
      x,
      y + w * 0.5,
      w * 0.5,
      w * 0.5,
      x + w,
      y + w * 0.5,
      x + w,
      y + h,
      x + w * 0.8,
      y + h,
      x + w * 0.8,
      y + w * 0.5,
      w * 0.3,
      w * 0.3,
      x + w * 0.2,
      y + w * 0.5,
      x + w * 0.2,
      y + h,
      p.surface1
    )
  end
  local points = {}
  local x, y = M.WIDTH * 0.9, 0
  while y < M.HEIGHT * 0.55 do
    points[#points + 1] = ("%.0f,%.0f"):format(x, y)
    x = x + (unit(seed .. "bolt" .. #points) - 0.5) * 120
    y = y + 50 + unit(seed .. "step" .. #points) * 60
  end
  add(
    parts,
    '<polyline points="%s" fill="none" stroke="%s" stroke-width="2" stroke-opacity="0.12"/>',
    table.concat(points, " "),
    p.yellow
  )
  motes(parts, seed, 25, p.mauve, right_edge(0.2), 0.6)
  return footer(parts)
end

-- Leon: the main hall of the police station, light falling through its tall windows in long beams
-- from the top right, dust hanging in them
local function rpd(p, seed)
  local parts = begin(p, {
    '<linearGradient id="beam" x1="0" y1="0" x2="0" y2="1">',
    ('<stop offset="0%%" stop-color="%s" stop-opacity="0.06"/>'):format(p.text),
    ('<stop offset="100%%" stop-color="%s" stop-opacity="0"/>'):format(p.text),
    "</linearGradient>",
  })
  for index = 0, 2 do
    local x = M.WIDTH * (0.74 + index * 0.08)
    add(
      parts,
      '<polygon points="%.0f,0 %.0f,0 %.0f,%d %.0f,%d" fill="url(#beam)"/>',
      x,
      x + 90,
      x - 260,
      M.HEIGHT,
      x - 380,
      M.HEIGHT
    )
  end
  motes(
    parts,
    seed,
    40,
    p.subtext0,
    { x = M.WIDTH * 0.6, y = 0, w = M.WIDTH * 0.4, h = M.HEIGHT },
    0.5
  )
  return footer(parts)
end

local function butterfly(parts, x, y, size, color, alpha)
  for side = -1, 1, 2 do
    add(
      parts,
      '<ellipse cx="%.0f" cy="%.0f" rx="%.0f" ry="%.0f" transform="rotate(%d %.0f %.0f)" fill="none" '
        .. 'stroke="%s" stroke-width="2" stroke-opacity="%.2f"/>',
      x + side * size * 0.55,
      y - size * 0.3,
      size * 0.55,
      size * 0.4,
      side * 25,
      x + side * size * 0.55,
      y - size * 0.3,
      color,
      alpha
    )
    add(
      parts,
      '<ellipse cx="%.0f" cy="%.0f" rx="%.0f" ry="%.0f" transform="rotate(%d %.0f %.0f)" fill="none" '
        .. 'stroke="%s" stroke-width="2" stroke-opacity="%.2f"/>',
      x + side * size * 0.4,
      y + size * 0.35,
      size * 0.35,
      size * 0.28,
      -side * 30,
      x + side * size * 0.4,
      y + size * 0.35,
      color,
      alpha
    )
  end
end

-- Ada: a vault lit by a laser grid, red beams crossing the right edge and the floor, and a red
-- butterfly resting in the top right corner
local function the_island(p, seed)
  local parts = begin(p, glow("laser", p.red, 0.10))
  glow_at(parts, "laser", M.WIDTH, M.HEIGHT * 0.6, 600)
  for index = 1, 9 do
    local y = M.HEIGHT * unit(seed .. "gy" .. index)
    add(
      parts,
      '<line x1="%.0f" y1="%.0f" x2="%d" y2="%.0f" stroke="%s" stroke-width="1.4" stroke-opacity="0.13"/>',
      M.WIDTH * 0.78,
      y,
      M.WIDTH,
      y + (unit(seed .. "gs" .. index) - 0.5) * 500,
      p.red
    )
  end
  butterfly(parts, M.WIDTH * 0.9, M.HEIGHT * 0.14, 70, p.red, 0.16)
  return footer(parts)
end

-- Wanda: a sitcom on an old set, scanlines over the edges of the picture and scarlet chaos magic
-- curling in from two corners
local function westview(p, seed)
  local parts = begin(p, glow("hex", p.red, 0.12))
  glow_at(parts, "hex", 0, 0, 520)
  glow_at(parts, "hex", M.WIDTH, M.HEIGHT, 620)
  for y = 0, M.HEIGHT, 6 do
    add(
      parts,
      '<rect x="0" y="%d" width="%.0f" height="2" fill="%s" fill-opacity="0.03"/>',
      y,
      M.WIDTH * 0.12,
      p.crust
    )
    add(
      parts,
      '<rect x="%.0f" y="%d" width="%.0f" height="2" fill="%s" fill-opacity="0.03"/>',
      M.WIDTH * 0.88,
      y,
      M.WIDTH * 0.12,
      p.crust
    )
  end
  for index = 1, 4 do
    local r = 120 + index * 70
    add(
      parts,
      '<path d="M %.0f %.0f A %d %d 0 0 1 %.0f %.0f" fill="none" stroke="%s" stroke-width="2" stroke-opacity="%.2f"/>',
      M.WIDTH - r,
      M.HEIGHT,
      r,
      r,
      M.WIDTH,
      M.HEIGHT - r,
      p.red,
      0.16 - index * 0.025
    )
  end
  motes(parts, seed, 30, p.red, right_edge(0.15), 0.7)
  return footer(parts)
end

-- Shadowheart: Shar's dark moon over the towers in the top right corner, black at the heart
-- inside a thin silver rim, and a violet mist along the floor
local function moonrise(p, seed)
  local parts =
    begin(p, vim.list_extend(glow("corona", p.lavender, 0.12), glow("mist", p.mauve, 0.08)))
  local cx, cy = M.WIDTH * 0.86, M.HEIGHT * 0.18
  glow_at(parts, "corona", cx, cy, 420)
  add(parts, '<circle cx="%.0f" cy="%.0f" r="190" fill="%s"/>', cx, cy, p.crust)
  ring(parts, cx, cy, 190, p.lavender, 2.5, 0.22)
  add(
    parts,
    '<ellipse cx="%.0f" cy="%d" rx="%.0f" ry="220" fill="url(#mist)"/>',
    M.WIDTH * 0.5,
    M.HEIGHT,
    M.WIDTH * 0.7
  )
  motes(parts, seed, 30, p.lavender, right_edge(0.28), 0.45)
  return footer(parts)
end

-- Psylocke: the Danger Room's holographic floor, a grid running to the horizon along the bottom,
-- and her psychic butterfly drawn in light in the top right corner
local function danger_room(p, seed)
  local parts = begin(p)
  local horizon = M.HEIGHT * 0.8
  local vanish = M.WIDTH * 0.5
  for index = -12, 12 do
    add(
      parts,
      '<line x1="%.0f" y1="%.0f" x2="%.0f" y2="%d" stroke="%s" stroke-width="1" stroke-opacity="0.07"/>',
      vanish + index * 10,
      horizon,
      vanish + index * 260,
      M.HEIGHT,
      p.mauve
    )
  end
  for index = 1, 7 do
    local y = horizon + (M.HEIGHT - horizon) * (index / 7) ^ 2
    add(
      parts,
      '<line x1="0" y1="%.0f" x2="%d" y2="%.0f" stroke="%s" stroke-width="1" stroke-opacity="0.07"/>',
      y,
      M.WIDTH,
      y,
      p.mauve
    )
  end
  butterfly(parts, M.WIDTH * 0.88, M.HEIGHT * 0.16, 120, p.pink, 0.14)
  motes(parts, seed, 20, p.pink, right_edge(0.18), 0.5)
  return footer(parts)
end

-- Magik: a stepping disc burning open in the bottom right corner, runes around its rim, Limbo's
-- fire glowing up from below and embers rising through it
local function limbo(p, seed)
  local parts = begin(p, glow("hell", p.peach, 0.12))
  glow_at(parts, "hell", M.WIDTH * 0.85, M.HEIGHT, 700)
  local cx, cy = M.WIDTH * 0.88, M.HEIGHT * 0.86
  ring(parts, cx, cy, 300, p.yellow, 3, 0.14)
  ring(parts, cx, cy, 262, p.yellow, 10, 0.08, "6 22")
  ring(parts, cx, cy, 230, p.peach, 1.5, 0.08)
  motes(parts, seed, 40, p.peach, right_edge(0.25), 0.8)
  return footer(parts)
end

-- Raven: Azarath at night, the soul self's violet glow in the top right corner inside a ring of
-- its sigils, and dark feathers drifting down the right edge
local function azarath(p, seed)
  local parts = begin(p, glow("soul", p.mauve, 0.12))
  local cx, cy = M.WIDTH * 0.88, M.HEIGHT * 0.2
  glow_at(parts, "soul", cx, cy, 560)
  ring(parts, cx, cy, 210, p.mauve, 1.5, 0.12, "28 10 4 10")
  add(parts, '<circle cx="%.0f" cy="%.0f" r="14" fill="%s" fill-opacity="0.22"/>', cx, cy, p.red)
  leaves(
    parts,
    seed,
    26,
    p.crust,
    right_edge(0.22),
    { rx = 22, ry = 6, alpha = 0.5, stroke = p.mauve }
  )
  return footer(parts)
end

-- Mai: the Shiranui dojo at sunset, a red sun in the top right corner, cherry blossoms drifting
-- down the right edge and her fan open in the bottom left corner
local function shiranui(p, seed)
  local parts = begin(p, glow("sun", p.red, 0.10))
  local cx, cy = M.WIDTH * 0.86, M.HEIGHT * 0.2
  glow_at(parts, "sun", cx, cy, 520)
  add(parts, '<circle cx="%.0f" cy="%.0f" r="200" fill="%s" fill-opacity="0.09"/>', cx, cy, p.red)
  leaves(parts, seed, 36, p.pink, right_edge(0.22), { rx = 8, ry = 5, alpha = 0.24 })
  local fx, fy = M.WIDTH * 0.04, M.HEIGHT * 0.98
  for rib = 0, 8 do
    local angle = math.rad(-90 + rib * 11.25)
    add(
      parts,
      '<line x1="%.0f" y1="%.0f" x2="%.0f" y2="%.0f" stroke="%s" stroke-width="2" stroke-opacity="0.10"/>',
      fx,
      fy,
      fx + math.cos(angle) * 300,
      fy + math.sin(angle) * 300,
      p.red
    )
  end
  add(
    parts,
    '<path d="M %.0f %.0f A 300 300 0 0 1 %.0f %.0f" fill="none" stroke="%s" stroke-width="3" stroke-opacity="0.12"/>',
    fx,
    fy - 300,
    fx + 300,
    fy,
    p.red
  )
  motes(
    parts,
    seed .. "ember",
    20,
    p.peach,
    { x = 0, y = M.HEIGHT * 0.7, w = M.WIDTH * 0.2, h = M.HEIGHT * 0.3 },
    0.6
  )
  return footer(parts)
end

-- a bat in flight, two scalloped wings around a small body
local function bat(parts, x, y, size, color, alpha)
  add(
    parts,
    '<path d="M %.0f %.0f q %.0f %.0f %.0f %.0f q %.0f %.0f %.0f %.0f q %.0f %.0f %.0f %.0f '
      .. 'q %.0f %.0f %.0f %.0f q %.0f %.0f %.0f %.0f q %.0f %.0f %.0f %.0f z" fill="%s" '
      .. 'fill-opacity="%.2f"/>',
    x,
    y,
    -size * 0.5,
    -size * 0.6,
    -size,
    -size * 0.2,
    size * 0.15,
    size * 0.35,
    size * 0.3,
    size * 0.45,
    size * 0.2,
    -size * 0.1,
    size * 0.5,
    size * 0.05,
    size * 0.3,
    -size * 0.15,
    size * 0.5,
    -size * 0.05,
    size * 0.15,
    -size * 0.1,
    size * 0.3,
    -size * 0.45,
    size * 0.5,
    -size * 0.4,
    -size * 1,
    size * 0.2,
    color,
    alpha
  )
end

-- Morrigan: a full moon over Makai in the top right corner, her bats crossing it and the towers
-- of the Aensland castle black against the bottom right corner
local function makai(p, seed)
  local parts = begin(p, glow("moon", p.rosewater, 0.14))
  local cx, cy = M.WIDTH * 0.84, M.HEIGHT * 0.2
  glow_at(parts, "moon", cx, cy, 480)
  add(
    parts,
    '<circle cx="%.0f" cy="%.0f" r="150" fill="%s" fill-opacity="0.10"/>',
    cx,
    cy,
    p.rosewater
  )
  ring(parts, cx, cy, 150, p.mauve, 2, 0.16)
  for index = 1, 9 do
    local x = M.WIDTH * (0.7 + unit(seed .. "bx" .. index) * 0.28)
    local y = M.HEIGHT * (0.08 + unit(seed .. "by" .. index) * 0.4)
    bat(parts, x, y, 18 + unit(seed .. "bs" .. index) * 26, p.crust, 0.75)
  end
  local ground = M.HEIGHT
  -- each tower's place across the screen and its height, both as shares of the screen
  local towers = { { 0.80, 0.30 }, { 0.86, 0.42 }, { 0.92, 0.34 }, { 0.97, 0.24 } }
  for index, tower in ipairs(towers) do
    local x, height = M.WIDTH * tower[1], M.HEIGHT * tower[2]
    local width = 60 + index * 6
    add(
      parts,
      '<path d="M %.0f %.0f v %.0f l %.0f %.0f l %.0f %.0f v %.0f z" fill="%s" fill-opacity="0.85"/>',
      x - width / 2,
      ground,
      -height,
      width / 2,
      -width * 0.9,
      width / 2,
      width * 0.9,
      height,
      p.crust
    )
  end
  motes(parts, seed, 24, p.yellow, right_edge(0.28), 0.4)
  return footer(parts)
end

-- Malevola: the city at night from the dispatch floor, hellfire glowing red in the top right
-- corner, a skyline with a few lit windows along the bottom right and embers rising through it
local function dispatch(p, seed)
  local parts = begin(p, glow("hellfire", p.red, 0.14))
  glow_at(parts, "hellfire", M.WIDTH * 0.9, M.HEIGHT * 0.15, 620)
  local x = M.WIDTH * 0.62
  local index = 0
  while x < M.WIDTH do
    index = index + 1
    local width = 50 + unit(seed .. "w" .. index) * 70
    local height = M.HEIGHT * (0.12 + unit(seed .. "h" .. index) * 0.3)
    add(
      parts,
      '<rect x="%.0f" y="%.0f" width="%.0f" height="%.0f" fill="%s" fill-opacity="0.9"/>',
      x,
      M.HEIGHT - height,
      width,
      height,
      p.crust
    )
    for window = 1, 4 do
      if unit(seed .. "lit" .. index .. window) > 0.55 then
        add(
          parts,
          '<rect x="%.0f" y="%.0f" width="6" height="9" fill="%s" fill-opacity="0.35"/>',
          x + 8 + unit(seed .. "wx" .. index .. window) * (width - 20),
          M.HEIGHT - height + 12 + unit(seed .. "wy" .. index .. window) * (height - 30),
          p.yellow
        )
      end
    end
    x = x + width + 6
  end
  motes(parts, seed, 36, p.peach, right_edge(0.3), 0.7)
  return footer(parts)
end

M.SCENES = {
  elden_ring = elden_ring,
  resident_evil = resident_evil,
  elizabeth = elizabeth,
  haligtree = haligtree,
  raya_lucaria = raya_lucaria,
  farum_azula = farum_azula,
  rpd = rpd,
  the_island = the_island,
  westview = westview,
  moonrise = moonrise,
  danger_room = danger_room,
  limbo = limbo,
  azarath = azarath,
  shiranui = shiranui,
  makai = makai,
  dispatch = dispatch,
}

--- The backdrop of a scene painted with a palette, nil when there is no such scene.
---@param scene string a franchise's name or the scene a character's skin names
---@param palette table<string, string> the region's colors
---@return string|nil svg
function M.svg(scene, palette)
  local draw = M.SCENES[scene]
  if not draw then
    return nil
  end
  return draw(palette, scene)
end

-- where the signature sits: the bottom right corner, like a name signed on a print
M.SIGNATURE = { right = 140, bottom = 120, size = 68, opacity = 0.55 }

local function escape_xml(text)
  return (text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

--- A backdrop signed in its corner by the skin's signature, in its color and handwriting.
---@param svg string a scene from M.svg
---@param signature { name: string }|nil the skin's signature, nil leaves the scene unsigned
---@param color string "#RRGGBB" the signature's color on this page
---@param font string|nil the skin's handwritten italic family
---@return string svg
function M.signed(svg, signature, color, font)
  if not signature then
    return svg
  end
  local families = font and (font .. ", cursive") or "cursive"
  local text = (
    '<text x="%d" y="%d" text-anchor="end" font-family="%s" font-style="italic" '
    .. 'font-size="%d" fill="%s" fill-opacity="%.2f">%s</text>'
  ):format(
    M.WIDTH - M.SIGNATURE.right,
    M.HEIGHT - M.SIGNATURE.bottom,
    escape_xml(families),
    M.SIGNATURE.size,
    color,
    M.SIGNATURE.opacity,
    escape_xml(signature.name)
  )
  return (svg:gsub("</svg>%s*$", function()
    return text .. "\n</svg>"
  end))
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
