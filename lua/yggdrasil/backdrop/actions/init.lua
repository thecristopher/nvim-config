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

-- a rolling line of hills from edge to edge, everything under it filled
local function hills(parts, top, swell, phase, color, alpha)
  local points = {}
  for step = 0, 40 do
    local at = step / 40
    local wave = math.sin(at * 7 + phase) * 0.6 + math.sin(at * 17 + phase * 2) * 0.25
    points[#points + 1] = ("L %.0f %.0f"):format(at * M.WIDTH, top - wave * swell)
  end
  add(
    parts,
    '<path d="M 0 %d %s L %d %d Z" fill="%s" fill-opacity="%.2f"/>',
    M.HEIGHT,
    table.concat(points, " "),
    M.WIDTH,
    M.HEIGHT,
    color,
    alpha
  )
end

-- Limgrave: hills rolling along the bottom under the mist, pollen drifting up the right edge and the
-- Elden Ring's broken arcs barely there in the top right corner, all of it out of the middle where the
-- code sits
local function limgrave(p, seed)
  local parts = begin(p, glow("mist", p.teal, 0.12))
  add(
    parts,
    '<ellipse cx="%.0f" cy="%.0f" rx="%.0f" ry="%.0f" fill="url(#mist)"/>',
    M.WIDTH * 0.7,
    M.HEIGHT * 0.86,
    M.WIDTH * 0.7,
    M.HEIGHT * 0.34
  )
  hills(parts, M.HEIGHT * 0.86, M.HEIGHT * 0.045, 0.6, p.teal, 0.06)
  hills(parts, M.HEIGHT * 0.91, M.HEIGHT * 0.035, 2.3, p.green, 0.07)
  hills(parts, M.HEIGHT * 0.96, M.HEIGHT * 0.025, 4.1, p.yellow, 0.08)
  local x, y = M.WIDTH * 0.88, M.HEIGHT * 0.14
  ring(parts, x, y, 330, p.peach, 2, 0.07, "120 34")
  ring(parts, x, y, 370, p.peach, 1.2, 0.05, "60 22 200 30")
  motes(parts, seed, 40, p.yellow, right_edge(0.26), 0.55)
  return footer(parts)
end

-- Raccoon City: rain slanting over the city at night, a red emergency light bleeding in from the
-- bottom left and the grain of an old tape
local function raccoon_city(p, seed)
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

-- Shadowheart: Shar's dark moon over the Shadowfell in the top right corner, black at the heart
-- inside a thin silver rim, and a violet mist along the floor
local function shadowfell(p, seed)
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
  limgrave = limgrave,
  raccoon_city = raccoon_city,
  haligtree = haligtree,
  the_island = the_island,
  westview = westview,
  shadowfell = shadowfell,
  danger_room = danger_room,
  limbo = limbo,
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

--- The file a backdrop renders to, named after what it shows so a new palette renders a new one.
---@param franchise string
---@param region string
---@param svg string
---@return string file name
function M.file_name(franchise, region, svg)
  local safe = region:lower():gsub("[^%w]+", "_")
  return ("%s_%s_%08x.png"):format(franchise, safe, hash(svg))
end

-- three worlds with their phases of the day, so a week never renders its own twice
M.KEPT = 20
-- a render takes seconds, so what one left half done this long ago is nobody's anymore
local ABANDONED_S = 3600

--- Names the renders nobody needs: the oldest images past the ones worth keeping, and what a render
--- cut short left behind. Anything this module does not write is never named.
---@param files { name: string, at: integer }[] what the folder holds and when each was written, in seconds
---@param in_use string[] file names that always stay
---@param now integer seconds
---@return string[] names
function M.stale(files, in_use, now)
  local images, names = {}, {}
  for _, file in ipairs(files) do
    local half = file.name:match("%.png%.%d+%.tmp$") or file.name:match("%.svg$")
    if half and now - file.at > ABANDONED_S then
      names[#names + 1] = file.name
    elseif file.name:match("%.png$") and not vim.tbl_contains(in_use, file.name) then
      images[#images + 1] = file
    end
  end
  table.sort(images, function(a, b)
    return a.at == b.at and a.name < b.name or a.at > b.at
  end)
  for index = M.KEPT + 1, #images do
    names[#names + 1] = images[index].name
  end
  return names
end

return M
