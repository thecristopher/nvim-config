-- Region lookups and the pure color math that turns palettes into UI colors.
local oklch = require("yggdrasil.themes.actions.oklch")
-- The palettes themselves come with the franchise, see yggdrasil/franchise/lore.
-- Every palette fills the same catppuccin slots, so the highlight rules never change.
local M = {}

--- The regions of the franchise in use anybody can choose, in picker order. The sealed ones stay out.
---@return table[]
function M.regions()
  local lore = require("yggdrasil.franchise").current()
  return require("yggdrasil.franchise.universe").open_regions(lore)
end

function M.names()
  return vim.tbl_map(function(region)
    return region.name
  end, M.regions())
end

--- A region by its name. It finds sealed ones too, so vim.g.yggdrasil_region can still pin one.
---@param name string|nil
---@return table|nil
function M.find(name)
  for _, region in ipairs(require("yggdrasil.franchise").current().regions) do
    if region.name == name then
      return region
    end
  end
  return nil
end

-- a stale or typo'd saved name should land you somewhere pretty, not on an error
function M.resolve(name)
  return M.find(name) or M.regions()[1]
end

-- the region after this one, wrapping around, for quick cycling
function M.next_name(name)
  local names = M.names()
  for index, candidate in ipairs(names) do
    if candidate == name then
      return names[index % #names + 1]
    end
  end
  return names[1]
end

--- Returns the region of the week, the same all week long in every repo and every launch, so its
--- character keeps you company until Monday.
---@param week string the week's Monday as YYYY-MM-DD
---@param franchise string franchise in use, so each world rolls its own region
---@param names string[] region names
---@return string region name
function M.of_the_week(week, franchise, names)
  -- the hash is stable across machines, so a week looks the same everywhere
  return names[require("yggdrasil.utils").hash(week .. franchise) % #names + 1]
end

--- Writes a pick with the date it holds for: a week's Monday for a region, a day for a phase.
---@param date string date as YYYY-MM-DD
---@param name string region or phase name
---@return string
function M.encode_choice(date, name)
  return date .. " " .. name
end

--- Reads a saved pick back, nil when it was made another week or names no region of this franchise.
---@param line string|nil what the state file holds
---@param week string this week's Monday as YYYY-MM-DD
---@return string|nil region name
function M.choice_for(line, week)
  local saved_week, name = (line or ""):match("^(%S+)%s+(%S+)$")
  if saved_week ~= week or not vim.tbl_contains(M.names(), name) then
    return nil
  end
  return name
end

local function to_rgb(hex)
  local r, g, b = hex:match("^#(%x%x)(%x%x)(%x%x)$")
  return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
end

-- mixes fg into bg, alpha 0 is pure bg and 1 is pure fg
function M.blend(fg, bg, alpha)
  local fr, fgreen, fb = to_rgb(fg)
  local br, bgreen, bb = to_rgb(bg)
  local function mix(top, bottom)
    return math.floor(alpha * top + (1 - alpha) * bottom + 0.5)
  end
  return ("#%02X%02X%02X"):format(mix(fr, br), mix(fgreen, bgreen), mix(fb, bb))
end

-- the light of the hour: from which hour each phase holds and how light its page sits in OKLCH.
-- The morning is the lightest and every phase after it a little deeper, so the editor darkens as
-- the day goes on, and the night also pulls every accent a step down (dim)
M.DAYLIGHT = {
  { phase = "night", from = 0, page = 0.195, dim = 0.03 },
  { phase = "dawn", from = 6, page = 0.25 },
  { phase = "morning", from = 8, page = 0.27 },
  { phase = "noon", from = 12, page = 0.255 },
  { phase = "afternoon", from = 15, page = 0.24 },
  { phase = "golden", from = 17, page = 0.225 },
  { phase = "night", from = 20, page = 0.195, dim = 0.03 },
}
-- every neutral as a step of lightness over the page, and how much of the page's color it keeps:
-- the backgrounds keep it all, the text only a warmth of it
M.LADDER = {
  crust = { lift = -0.045, color = 1 },
  mantle = { lift = -0.022, color = 1 },
  base = { lift = 0, color = 1 },
  surface0 = { lift = 0.045, color = 0.95 },
  surface1 = { lift = 0.085, color = 0.9 },
  surface2 = { lift = 0.125, color = 0.85 },
  overlay0 = { lift = 0.27, color = 0.7 },
  overlay1 = { lift = 0.34, color = 0.6 },
  overlay2 = { lift = 0.41, color = 0.55 },
  subtext0 = { lift = 0.5, color = 0.45 },
  subtext1 = { lift = 0.57, color = 0.4 },
  text = { lift = 0.66, color = 0.32 },
}
-- how much of the main color's chroma the page keeps: enough to be its world, never enough to be mud
M.PAGE_TINT = { share = 0.3, min = 0.018, max = 0.042 }
-- the colored slots, each kept in its own hue and lightness inside the band code reads well in
M.ACCENTS = {
  "yellow",
  "peach",
  "green",
  "teal",
  "lavender",
  "mauve",
  "red",
  "maroon",
  "rosewater",
  "flamingo",
  "blue",
  "sapphire",
  "sky",
  "pink",
}
M.ACCENT_LIGHTNESS = { min = 0.7, max = 0.86 }
M.ACCENT_CHROMA = { min = 0.06, max = 0.17 }
-- the contrast every accent keeps on the page, so code still reads at 4.5 on the brightest tint
-- it sits on (the insert cursor line, the selection, a changed diff line)
M.ACCENT_CONTRAST = 7.2
-- the main color leads, a little richer than the other accents
M.MAIN_CHROMA = { boost = 1.1, min = 0.1, max = 0.18 }

--- The phase of the day an hour falls in.
---@param hour integer 0 to 23
---@return table phase from DAYLIGHT
function M.phase(hour)
  local current = M.DAYLIGHT[1]
  for _, phase in ipairs(M.DAYLIGHT) do
    if hour >= phase.from then
      current = phase
    end
  end
  return current
end

--- The phase that goes by a name, nil for "auto" or a name no phase has.
---@param name string|nil
---@return table|nil one of DAYLIGHT
function M.phase_named(name)
  for _, phase in ipairs(M.DAYLIGHT) do
    if phase.phase == name then
      return phase
    end
  end
  return nil
end

--- The phases a pick can hold, each once, in the order the day goes through them.
---@return string[]
function M.phase_names()
  local names, seen = {}, {}
  for _, phase in ipairs(M.DAYLIGHT) do
    if not seen[phase.phase] then
      seen[phase.phase] = true
      table.insert(names, phase.phase)
    end
  end
  return names
end

-- what each phase does to the region, shown beside it in the picker
M.PHASE_LABELS = {
  auto = "Follows the hour",
  night = "The deepest page, the accents a step down",
  dawn = "A soft page as the day starts",
  morning = "The lightest page of the day",
  noon = "A page a little deeper",
  afternoon = "Deeper still, the evening is coming",
  golden = "The page sinking toward the night",
}

--- Reads a held phase back, nil when it was held another day, says auto or names no phase.
---@param line string|nil what the state file holds
---@param day string today as YYYY-MM-DD
---@return string|nil phase name
function M.phase_choice_for(line, day)
  local saved_day, name = (line or ""):match("^(%S+)%s+(%S+)$")
  if saved_day ~= day or not M.phase_named(name) then
    return nil
  end
  return name
end

--- The key a lit region is kept under. Two franchises can share a region name (haligtree is
--- Malenia in Elden Ring and in Elizabeth), so the franchise is part of it.
---@param franchise string
---@param region string region name
---@param phase string phase name
---@return string
function M.daylight_key(franchise, region, phase)
  return ("%s:%s:%s"):format(franchise, region, phase)
end

local function clamp(value, range)
  return math.max(range.min, math.min(range.max, value))
end

-- lightness a color climbs per step while it reads too faintly on its page
local LIGHTNESS_STEP = 0.005

--- The color at an OKLCH point, lifted in lightness alone until it reads at ACCENT_CONTRAST on
--- the page.
---@param lightness number
---@param chroma number
---@param hue number
---@param page string "#RRGGBB"
---@return string
function M.readable(lightness, chroma, hue, page)
  local color = oklch.from_lch(lightness, chroma, hue)
  while M.contrast(color, page) < M.ACCENT_CONTRAST and lightness < 1 do
    lightness = lightness + LIGHTNESS_STEP
    color = oklch.from_lch(lightness, chroma, hue)
  end
  return color
end

--- An accent as a phase wears it: its own hue, its lightness and chroma kept inside the band code
--- reads well in, so a red stays red and a gold stays gold, a step down when the phase dims and
--- never too faint for its page.
---@param color string "#RRGGBB"
---@param dim number lightness taken away
---@param page string "#RRGGBB"
---@param most? number the most chroma it may keep, the band's own by default
---@return string
function M.accent(color, dim, page, most)
  local lightness, chroma, hue = oklch.to_lch(color)
  return M.readable(
    clamp(lightness, M.ACCENT_LIGHTNESS) - dim,
    math.min(clamp(chroma, M.ACCENT_CHROMA), most or 1),
    hue,
    page
  )
end

--- A region's palette in a phase, every color built in OKLCH from one main color: the page and
--- every neutral climb the LADDER from the phase's page lightness in the main color's hue, and
--- the accents keep their own hues.
---@param p table the region's palette as the lore writes it
---@param phase table from M.DAYLIGHT
---@param main string "#RRGGBB" the color the page is tinted with
---@param calm? { page?: number, main?: number, accents?: number } the most chroma each may keep, for
---a world whose colors tire the eye at the strength the others wear them
---@return table palette
function M.lit_palette(p, phase, main, calm)
  calm = calm or {}
  local _, main_chroma, main_hue = oklch.to_lch(main)
  local tint = math.min(clamp(main_chroma * M.PAGE_TINT.share, M.PAGE_TINT), calm.page or 1)
  local dim = phase.dim or 0
  local lit = {}
  for slot, step in pairs(M.LADDER) do
    lit[slot] = oklch.from_lch(phase.page + step.lift, tint * step.color, main_hue)
  end
  for _, slot in ipairs(M.ACCENTS) do
    -- an error still has to look like one, however calm the world is
    local most = slot ~= "red" and calm.accents or nil
    lit[slot] = p[slot] and M.accent(p[slot], dim, lit.base, most)
  end
  local main_lightness, accent_chroma, accent_hue = oklch.to_lch(p.yellow)
  lit.yellow = M.readable(
    clamp(main_lightness, M.ACCENT_LIGHTNESS) - dim,
    math.min(clamp(accent_chroma * M.MAIN_CHROMA.boost, M.MAIN_CHROMA), calm.main or 1),
    accent_hue,
    lit.base
  )
  return lit
end

--- A region as it looks in a phase of the day, a copy named after the phase so its compiled colors
--- never mix with another phase's. Its main color is its accent (yellow). A region may carry a
--- table named after the phase (`night = { color, palette }`): its color names the slot the page
--- is tinted with instead, and its palette slots are worn as they are, over everything built. Its
--- `calm` caps how much color the page and the accents keep in every phase, and its color tints the
--- page wherever the phase names none.
---@param region table with name and palette
---@param phase table from M.phase
---@return table region
function M.daylight(region, phase)
  local own = region[phase.phase] or {}
  local lit = vim.deepcopy(region)
  lit.phase = phase.phase
  local main = region.palette[own.color or (region.calm or {}).color or "yellow"]
  lit.palette =
    vim.tbl_extend("force", lit.palette, M.lit_palette(region.palette, phase, main, region.calm))
  for slot, color in pairs(own.palette or {}) do
    lit.palette[slot] = color
  end
  -- A hand painted surface ladder can replace the tints normally mixed from gold.
  if region.editor and region.editor.use_surfaces then
    local p = lit.palette
    p.panel, p.cursorline, p.cursorline_insert = p.surface0, p.surface1, p.surface2
  end
  M.lift_to_floors(lit.palette)
  return lit
end

local function channel_luminance(value)
  local c = value / 255
  return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end

local function luminance(hex)
  local r, g, b = to_rgb(hex)
  return 0.2126 * channel_luminance(r)
    + 0.7152 * channel_luminance(g)
    + 0.0722 * channel_luminance(b)
end

-- WCAG contrast ratio, 1 means identical and 21 is black on white
function M.contrast(a, b)
  local light, dark = luminance(a), luminance(b)
  if light < dark then
    light, dark = dark, light
  end
  return (light + 0.05) / (dark + 0.05)
end

-- accents differ wildly in brightness, so mix until the result reads the same in every region
function M.tint_to_contrast(fg, bg, target)
  for step = 1, 100 do
    local mixed = M.blend(fg, bg, step / 100)
    if M.contrast(mixed, bg) >= target then
      return mixed
    end
  end
  return fg
end

--- Returns a color's hue in degrees and its saturation, the way HSL measures them.
---@param hex string "#RRGGBB"
---@return number hue from 0 to 360
---@return number saturation from 0 to 1
function M.hue(hex)
  local r, g, b = to_rgb(hex)
  r, g, b = r / 255, g / 255, b / 255
  local max, min = math.max(r, g, b), math.min(r, g, b)
  local delta = max - min
  if delta == 0 then
    return 0, 0
  end
  local lightness = (max + min) / 2
  local saturation = delta / (1 - math.abs(2 * lightness - 1))
  local hue
  if max == r then
    hue = ((g - b) / delta) % 6
  elseif max == g then
    hue = (b - r) / delta + 2
  else
    hue = (r - g) / delta + 4
  end
  return hue * 60, saturation
end

--- Returns how far apart two colors sit on the color wheel, from 0 to 180 degrees.
---@param a string "#RRGGBB"
---@param b string "#RRGGBB"
---@return number
function M.hue_distance(a, b)
  local distance = math.abs(M.hue(a) - M.hue(b)) % 360
  return math.min(distance, 360 - distance)
end

--- A color in the tone of a page: its own lightness, the page's hue and chroma, so a fill mixed
--- from a gray reads as a lighter patch of the same background instead of a gray one.
---@param color string "#RRGGBB"
---@param page string "#RRGGBB"
---@return string
function M.in_tone_of(color, page)
  local lightness = oklch.to_lch(color)
  local _, chroma, hue = oklch.to_lch(page)
  return oklch.from_lch(lightness, chroma, hue)
end

-- a token and an error underline must never be mistaken for each other
M.ERROR_HUE_GAP = 35
-- grays carry no hue, so they never clash with the error color
M.HUELESS = 0.15
-- the colors a color falls back to, in order, when it sits too close to the error color
local AWAY_FROM_ERROR = { "mauve", "lavender", "peach", "sky", "teal", "pink", "blue" }
-- two roles closer than this on the color wheel read as one
M.ROLE_HUE_GAP = 25

--- Tells whether a color reads apart from the region's error color.
---@param p table region palette
---@param color string "#RRGGBB"
---@return boolean
function M.apart_from_error(p, color)
  local _, saturation = M.hue(color)
  return saturation < M.HUELESS or M.hue_distance(color, p.red) >= M.ERROR_HUE_GAP
end

local function saturated(color)
  local _, saturation = M.hue(color)
  return saturation >= M.HUELESS
end

-- whether a color reads apart from every color another role already wears
local function apart_from_taken(color, taken)
  for _, other in ipairs(taken or {}) do
    if saturated(color) and saturated(other) and M.hue_distance(color, other) < M.ROLE_HUE_GAP then
      return false
    end
  end
  return true
end

local function fits(p, color, taken)
  return M.apart_from_error(p, color) and apart_from_taken(color, taken)
end

--- Returns the color itself, or the first fallback that reads apart from the error color and from
--- the colors other roles already wear.
---@param p table region palette
---@param color string "#RRGGBB"
---@param taken? string[] colors other roles already wear
---@param fallbacks? string[] palette slots or colors to try, AWAY_FROM_ERROR by default
---@return string
function M.away_from_error(p, color, taken, fallbacks)
  if fits(p, color, taken) then
    return color
  end
  for _, slot in ipairs(fallbacks or AWAY_FROM_ERROR) do
    local candidate = p[slot] or slot
    if fits(p, candidate, taken) and M.contrast(candidate, p.base) >= 4.5 then
      return candidate
    end
  end
  return color
end

--- Dims a color until its contrast on the background stays under a ceiling, so it never outshines
--- the text.
---@param fg string "#RRGGBB"
---@param bg string "#RRGGBB"
---@param ceiling number contrast ratio it must stay under
---@return string
function M.cap_contrast(fg, bg, ceiling)
  for step = 100, 1, -1 do
    local mixed = M.blend(fg, bg, step / 100)
    if M.contrast(mixed, bg) <= ceiling then
      return mixed
    end
  end
  return fg
end

-- comments read at the WCAG body text minimum even on the insert cursor line, the strongest tint
-- under code being written, and stay under the code
M.COMMENT_CONTRAST = 4.5
-- the least any text people read keeps on its own surface, and the same with room to spare for the
-- cursor line, which every region warms a little more in yggdrasil/chrome/art
M.READING = 4.5
M.LINE_READING = 4.8

-- the contrast each palette slot needs where it is read: the grays carry line numbers, delimiters,
-- footers and inlay hints, the accent carries text drawn on it, and red carries the error messages
M.SLOT_FLOORS = { overlay0 = 3.0, overlay1 = 4.0, overlay2 = 4.5, yellow = 4.5, red = 4.5 }
-- the grays people read, measured on the raised strip under the resting tabs, the folds and the
-- panels, a step apart so the dimmer one still looks dimmer. A region as the lore writes it only has
-- to reach SLOT_FLOORS, daylight lifts it to these
M.STRIP_FLOORS = { overlay1 = 4.5, overlay2 = 5.2 }

--- Returns the contrast a palette slot reaches where it is read: red on its own diagnostic
--- background, every other slot on the base.
---@param p table region palette
---@param slot string palette slot
---@return number
function M.slot_contrast(p, slot)
  if slot == "red" then
    return M.contrast(p.red, M.blend(p.red, p.base, 0.10))
  end
  return M.contrast(p[slot], p.base)
end

--- Lifts every slot that falls under its SLOT_FLOORS toward the text until it reads again, the way
--- a palette is fixed by hand, so a leaning background never sinks the line numbers or the errors.
---@param p table palette, changed in place
function M.lift_to_floors(p)
  for slot, floor in pairs(M.SLOT_FLOORS) do
    local color = p[slot]
    for step = 1, 100 do
      if not color or M.slot_contrast(p, slot) >= floor then
        break
      end
      p[slot] = M.blend(p.text, color, step / 100)
    end
  end
  for slot, floor in pairs(p.surface0 and M.STRIP_FLOORS or {}) do
    p[slot] = p[slot] and M.lift(p[slot], p.text, p.surface0, floor)
  end
end

--- Mixes the least of a brighter color a gray needs to read on a surface.
---@param color string "#RRGGBB"
---@param toward string "#RRGGBB" the color it climbs to, the text most times
---@param surface string "#RRGGBB" what it is read on
---@param floor number contrast ratio to reach
---@return string
function M.lift(color, toward, surface, floor)
  for step = 0, 100 do
    local mixed = M.blend(toward, color, step / 100)
    if M.contrast(mixed, surface) >= floor then
      return mixed
    end
  end
  return toward
end

--- Tints a background as much as asked, or less when the text on it would stop reading.
---@param tint string "#RRGGBB"
---@param page string "#RRGGBB"
---@param alpha number the most of the tint it takes
---@param text string "#RRGGBB" the faintest color read on it
---@return string
function M.readable_tint(tint, page, alpha, text)
  for step = 0, 50 do
    local mixed = M.blend(tint, page, alpha * (1 - step / 50))
    if M.contrast(text, mixed) >= M.READING then
      return mixed
    end
  end
  return page
end

-- tinted backgrounds are derived, so a new region only needs its 26 base colors
function M.derive(p)
  local tint = function(color, alpha)
    return M.blend(color, p.base, alpha)
  end
  local text_contrast = M.contrast(p.text, p.base)
  local cursorline = p.cursorline or tint(p.yellow, 0.06)
  local cursorline_insert = p.cursorline_insert or tint(p.yellow, 0.16)
  local comment =
    M.tint_to_contrast(M.blend(p.yellow, p.subtext0, 0.12), cursorline_insert, M.COMMENT_CONTRAST)
  local on_line = M.lift(p.overlay1, p.text, cursorline, M.LINE_READING)
  return {
    -- the accent marks focus (the cursor number, the mode, the scope), the tokens get their own
    -- colors so a keyword never looks like an error in a red region
    keyword = M.away_from_error(p, p.yellow),
    -- functions stay a step under the text, which is always the brightest thing on screen
    func = M.cap_contrast(p.rosewater, p.base, text_contrast * 0.88),
    comment = comment,
    -- delimiters and code lenses, dimmer than a comment and still read on the cursor line
    quiet = on_line,
    -- the folders of a picker are read on the chosen row too, the brightest fill of all
    picker_dir = M.lift(p.overlay1, p.text, p.surface1, M.READING),
    border = M.blend(p.yellow, p.overlay1, 0.4),
    search = M.away_from_error(p, p.yellow),
    cursorline = cursorline,
    cursorline_insert = cursorline_insert,
    visual = tint(p.rosewater, 0.15),
    -- slot_contrast measures red on this same tint, keep them together
    diag_error_bg = tint(p.red, 0.10),
    diag_warn_bg = tint(p.peach, 0.10),
    diag_hint_bg = tint(p.teal, 0.10),
    diag_info_bg = tint(p.blue, 0.10),
    diff_add = tint(p.green, 0.12),
    diff_change = tint(p.yellow, 0.08),
    diff_delete = tint(p.red, 0.12),
    diff_text = M.readable_tint(p.yellow, p.base, 0.18, comment),
    indent = tint(p.overlay0, 0.35),
    indent_scope = tint(p.yellow, 0.25),
    glance_preview = tint(p.surface0, 0.45),
    inlay = tint(p.surface0, 0.64),
    glance_cursorline = tint(p.yellow, 0.08),
    -- only ever drawn on the cursor line
    blame = on_line,
    stopped_line = tint(p.yellow, 0.14),
    -- a whisper of the accent keeps side panels warm with the character instead of plain gray
    panel = p.panel or M.tint_to_contrast(M.blend(p.yellow, p.surface0, 0.12), p.base, 1.07),
    separator = M.tint_to_contrast(p.yellow, p.base, 2.0),
  }
end

-- every role a skin's syntax signature paints, and the color it takes when the skin names none:
-- a derived color by name (see M.derive) or a palette slot
M.SYNTAX_DEFAULTS = {
  keyword = "keyword",
  ["function"] = "func",
  type = "lavender",
  string = "green",
  constant = "peach",
  comment = "comment",
  property = "func",
}
-- roles that carry the code's structure, in the order they pick: each reads apart from the error
-- color and from the roles before it, falling back through its own list. Functions fall back to a
-- calm near text gray, keywords and types to the cool slots
local STRUCTURAL = { "keyword", "function", "type" }
local function structural_fallbacks(p, role)
  if role == "function" then
    local gray = M.cap_contrast(p.subtext1, p.base, M.contrast(p.text, p.base) * 0.88)
    return { gray, "peach", "sky", "teal" }
  end
  if role == "type" then
    return { "lavender", "sky", "teal", "blue", "mauve", "peach" }
  end
  return AWAY_FROM_ERROR
end

-- under this saturation a function's color reads as one more shade of the text
M.MUTED_FUNCTION = 0.3

--- Tells whether a function color is too muted to stand apart from the text by color alone.
---@param color string "#RRGGBB"
---@return boolean
function M.muted(color)
  local _, saturation = M.hue(color)
  return saturation < M.MUTED_FUNCTION
end

-- a function that wears the text's gray and no style reads like any variable, so it takes the
-- weight the color could not give it
local function function_style(color, style)
  if #style == 0 and M.muted(color) then
    return { "bold" }
  end
  return style
end

--- Tells whether a syntax role's color names something a region provides.
---@param name string a derived color or a palette slot
---@param p table region palette
---@return boolean
function M.known_color(name, p)
  return M.derive(p)[name] ~= nil or p[name] ~= nil
end

--- Resolves a skin's syntax signature into one color and style per role for a region.
---@param p table region palette
---@param syntax table|nil skin.syntax, roles as { color?: string, style?: string[] }
---@return table<string, { fg: string, style: string[] }>
function M.syntax(p, syntax)
  syntax = syntax or {}
  local tints = M.derive(p)
  local function pick(role)
    local spec = syntax[role] or {}
    local name = spec.color or M.SYNTAX_DEFAULTS[role]
    return tints[name] or p[name] or tints[M.SYNTAX_DEFAULTS[role]], spec.style or {}
  end
  local roles, taken = {}, {}
  for _, role in ipairs(STRUCTURAL) do
    local color, style = pick(role)
    color = M.away_from_error(p, color, taken, structural_fallbacks(p, role))
    if role == "function" then
      style = function_style(color, style)
    end
    table.insert(taken, color)
    roles[role] = { fg = color, style = style }
  end
  for role in pairs(M.SYNTAX_DEFAULTS) do
    if not roles[role] then
      local color, style = pick(role)
      roles[role] = { fg = color, style = style }
    end
  end
  return roles
end

-- one indent level per color, accent first so the outermost block reads as the region
function M.rainbow(p)
  return { p.yellow, p.lavender, p.teal, p.sky, p.peach, p.red }
end

M.GUIDE_ALPHA = 0.4

--- Returns the rainbow faded toward the background, so the full strength scope is the only loud guide.
---@param p table region palette
---@return string[] one hex color per indent level
function M.indent_guides(p)
  return vim.tbl_map(function(color)
    return M.blend(color, p.base, M.GUIDE_ALPHA)
  end, M.rainbow(p))
end

-- what the cursor line and its number look like in each mode, matching the statusline colors
function M.mode_look(p, tints, mode)
  local first = (mode or "n"):sub(1, 1)
  local looks = {
    i = { cursorline = tints.cursorline_insert, number = p.green },
    v = { cursorline = tints.cursorline, number = p.lavender },
    V = { cursorline = tints.cursorline, number = p.lavender },
    ["\22"] = { cursorline = tints.cursorline, number = p.lavender },
    R = { cursorline = tints.cursorline_insert, number = p.red },
    c = { cursorline = tints.cursorline, number = p.peach },
    t = { cursorline = tints.cursorline, number = p.sky },
  }
  return looks[first] or { cursorline = tints.cursorline, number = p.yellow }
end

-- the cursor wears the same mode colors as the line number, normal mode keeps the plain Cursor
M.CURSOR_GROUPS = {
  i = "YggCursorInsert",
  v = "YggCursorVisual",
  V = "YggCursorVisual",
  ["\22"] = "YggCursorVisual",
  R = "YggCursorReplace",
  c = "YggCursorCommand",
}

--- Returns the highlight group the cursor uses in a mode.
---@param mode string|nil mode as nvim_get_mode or ModeChanged reports it
---@return string group name
function M.cursor_group(mode)
  return M.CURSOR_GROUPS[(mode or "n"):sub(1, 1)] or "Cursor"
end

-- the shapes a skin without its own cursor wears
M.CURSOR_SHAPES = { normal = "block", insert = "ver25", replace = "hor20" }

--- Returns the guicursor value that paints each mode with its cursor group, in the skin's shapes.
---@param shapes { normal: string, insert: string, replace: string }|nil skin.cursor, guicursor shapes with any blink
---@return string
function M.guicursor(shapes)
  shapes = vim.tbl_extend("force", M.CURSOR_SHAPES, shapes or {})
  return table.concat({
    "n-sm:" .. shapes.normal .. "-Cursor",
    "o:hor50-Cursor",
    "v:block-" .. M.CURSOR_GROUPS.v,
    "i-ci-ve:" .. shapes.insert .. "-" .. M.CURSOR_GROUPS.i,
    "r-cr:" .. shapes.replace .. "-" .. M.CURSOR_GROUPS.R,
    "c:ver25-" .. M.CURSOR_GROUPS.c,
    "t:block-blinkon500-blinkoff500-TermCursor",
  }, ",")
end

function M.lualine_theme(p)
  local function mode(accent)
    return {
      a = { fg = p.base, bg = accent, gui = "bold" },
      b = { fg = p.text, bg = p.surface1 },
      c = { fg = p.subtext0, bg = p.surface0 },
    }
  end
  return {
    normal = mode(p.yellow),
    insert = mode(p.green),
    visual = mode(p.lavender),
    replace = mode(p.red),
    command = mode(p.peach),
    terminal = mode(p.sky),
    inactive = {
      a = { fg = p.subtext0, bg = p.base },
      b = { fg = p.subtext0, bg = p.base },
      c = { fg = p.subtext0, bg = p.base },
    },
  }
end

-- the pieces of a tab bufferline paints on their own, each with the color it adds to the tab's
local function tab_pieces(p)
  local pieces = {
    modified = p.yellow,
    pick = p.red,
  }
  for level, color in pairs({ error = p.red, warning = p.peach, info = p.blue, hint = p.teal }) do
    pieces[level .. "_diagnostic"] = color
  end
  return pieces
end

-- the ones that wear the tab's own text color. A file with errors keeps its name's color too, the
-- glyph beside it carries the severity
local TAB_TEXT = {
  "buffer",
  "close_button",
  "numbers",
  "duplicate",
  "diagnostic",
  "error",
  "warning",
  "info",
  "hint",
}

--- The tab line's colors: every piece of a tab shares its background and its underline, so no
--- state of a tab shows seams.
---@param p table region palette
---@return table<string, table> bufferline highlights
function M.bufferline_highlights(p)
  local page, strip, accent = p.base, p.surface0, p.yellow
  local looks = {
    [""] = { fg = p.overlay1, bg = strip, italic = false },
    -- the file on screen while a panel has the focus: still the open tab, without the underline
    _visible = { fg = p.subtext0, bg = page, italic = false },
    _selected = { fg = p.text, bg = page, sp = accent, bold = true, italic = false },
  }
  local groups = {
    fill = { bg = page },
    indicator_selected = { fg = accent, bg = page, sp = accent },
    indicator_visible = { fg = page, bg = page },
    trunc_marker = { fg = p.overlay1, bg = page },
    tab = { fg = p.overlay1, bg = strip },
    tab_selected = { fg = accent, bg = page, sp = accent, bold = true },
    tab_separator = { fg = page, bg = strip },
    tab_separator_selected = { fg = page, bg = page, sp = accent },
    tab_close = { fg = p.overlay1, bg = page },
  }
  for state, look in pairs(looks) do
    for _, piece in ipairs(TAB_TEXT) do
      groups[piece .. state] = vim.deepcopy(look)
    end
    for piece, color in pairs(tab_pieces(p)) do
      groups[piece .. state] = vim.tbl_extend("force", look, { fg = color })
    end
    groups["separator" .. state] = { fg = page, bg = look.bg, sp = look.sp }
  end
  -- bufferline calls a resting tab's own text "background"
  groups.background, groups.buffer = groups.buffer, nil
  return groups
end

return M
