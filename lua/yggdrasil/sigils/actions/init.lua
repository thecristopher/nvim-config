-- Pure pieces of the sigils: where each one sits in the Yggdrasil Sigils font and how a skin trades
-- its Nerd Font glyphs for them.
local M = {}

-- the first codepoint of the font, in the Supplementary Private Use Area B that no Nerd Font uses
M.FIRST = 0x10E000

-- in the order scripts/sigils.py draws them, each one sits at FIRST plus its index
M.NAMES = {
  "grace",
  "ring",
  "rune",
  "herb",
  "drop",
  "key",
  "heart",
  "mask",
  "sparkle",
  "rot_flower",
  "crescent",
  "flame",
  "wing",
  "badge",
  "butterfly",
  "tiara",
  "eclipse",
  "blade",
  "disc",
  "gem",
  "fan",
  "marigold",
  "stars",
  "raven",
  "monogram",
  "kiss",
}

M.FAMILY = "Yggdrasil Sigils"

M.FONT_FILE = "YggdrasilSigils.otf"

--- The folders a terminal takes the font from, empty on Windows, where Ghostty does not run.
---@param platform YggdrasilPlatform
---@param env table<string, string|nil>
---@return string[]
function M.font_folders(platform, env)
  local home = env.HOME or ""
  if platform == "mac" then
    return { vim.fs.joinpath(home, "Library", "Fonts"), "/Library/Fonts" }
  end
  if platform == "windows" then
    return {}
  end
  local data = env.XDG_DATA_HOME
  if not data or data == "" then
    data = vim.fs.joinpath(home, ".local", "share")
  end
  return {
    vim.fs.joinpath(data, "fonts"),
    vim.fs.joinpath(home, ".fonts"),
    "/usr/local/share/fonts",
    "/usr/share/fonts",
  }
end

--- The character a sigil is drawn at.
---@param name string one of NAMES
---@return string|nil character (nil for a sigil the font does not draw)
function M.char(name)
  for index, known in ipairs(M.NAMES) do
    if known == name then
      return vim.fn.nr2char(M.FIRST + index - 1)
    end
  end
  return nil
end

--- The range Ghostty maps to the font, as font-codepoint-map takes it.
---@return string
function M.codepoint_map()
  return ("U+%X-U+%X=%s"):format(M.FIRST, M.FIRST + 0xFF, M.FAMILY)
end

local function swap_text(text, trades)
  for glyph, sigil in pairs(trades) do
    text = text:gsub(vim.pesc(glyph), sigil)
  end
  return text
end

--- Trades every Nerd Font glyph a skin names in its sigils for the sigil, in every string of the
--- skin, nested tables included. Glyphs with no sigil drawn stay as they are.
---@param skin table the franchise skin, changed in place
---@param sigils table<string, string>|nil Nerd Font glyph to sigil name
---@return table skin
function M.wear(skin, sigils)
  local trades = {}
  for glyph, name in pairs(sigils or {}) do
    trades[glyph] = M.char(name)
  end
  if next(trades) == nil then
    return skin
  end
  local function walk(node)
    for key, value in pairs(node) do
      if type(value) == "string" then
        node[key] = swap_text(value, trades)
      elseif type(value) == "table" and key ~= "sigils" then
        walk(value)
      end
    end
  end
  walk(skin)
  return skin
end

return M
