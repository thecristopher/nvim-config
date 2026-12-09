-- OKLab and OKLCH, the perceptual color spaces the palettes are built in: a step of lightness looks
-- the same in every hue, so one ladder of steps gives every region the same depth. Pure math.
local M = {}

local function to_linear(byte)
  local c = byte / 255
  return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end

local function to_byte(linear)
  local c = math.max(0, math.min(1, linear))
  c = c <= 0.0031308 and 12.92 * c or 1.055 * c ^ (1 / 2.4) - 0.055
  return math.floor(c * 255 + 0.5)
end

local function cbrt(x)
  return x < 0 and -((-x) ^ (1 / 3)) or x ^ (1 / 3)
end

--- A color in OKLab.
---@param hex string "#RRGGBB"
---@return number L lightness from 0 to 1
---@return number a
---@return number b
function M.to_oklab(hex)
  local r = to_linear(tonumber(hex:sub(2, 3), 16))
  local g = to_linear(tonumber(hex:sub(4, 5), 16))
  local b = to_linear(tonumber(hex:sub(6, 7), 16))
  local l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  local m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  local s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  return 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
end

local function to_linear_rgb(L, a, b)
  local l = (L + 0.3963377774 * a + 0.2158037573 * b) ^ 3
  local m = (L - 0.1055613458 * a - 0.0638541728 * b) ^ 3
  local s = (L - 0.0894841775 * a - 1.2914855480 * b) ^ 3
  return 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
    -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
    -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
end

local SLACK = 0.0001

local function in_gamut(r, g, b)
  return math.min(r, g, b) >= -SLACK and math.max(r, g, b) <= 1 + SLACK
end

--- A color in OKLCH.
---@param hex string "#RRGGBB"
---@return number L lightness from 0 to 1
---@return number C chroma, 0 is gray
---@return number h hue in degrees
function M.to_lch(hex)
  local L, a, b = M.to_oklab(hex)
  -- LuaJIT's math.atan takes one argument, atan2 is the two argument one
  return L, math.sqrt(a * a + b * b), math.deg(math.atan2(b, a)) % 360
end

-- how much chroma each step gives back while a color falls outside what sRGB can show
local GAMUT_STEP = 0.93
local GAMUT_TRIES = 40

--- The color at an OKLCH point, its chroma lowered until sRGB can show it, so its hue and its
--- lightness stay exactly as asked.
---@param L number lightness from 0 to 1
---@param C number chroma
---@param h number hue in degrees
---@return string "#RRGGBB"
function M.from_lch(L, C, h)
  local cos, sin = math.cos(math.rad(h)), math.sin(math.rad(h))
  local r, g, b = to_linear_rgb(L, C * cos, C * sin)
  for _ = 1, GAMUT_TRIES do
    if in_gamut(r, g, b) then
      break
    end
    C = C * GAMUT_STEP
    r, g, b = to_linear_rgb(L, C * cos, C * sin)
  end
  return ("#%02X%02X%02X"):format(to_byte(r), to_byte(g), to_byte(b))
end

return M
