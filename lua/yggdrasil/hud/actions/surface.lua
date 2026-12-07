-- The modern surface every HUD view can stand on: filled cards with soft half cell edges, rules
-- that fade out into the background a cell at a time, pills with round ends and small labels led
-- by an accent bar. Pure: text in, chunks and highlight looks out.
local themes = require("yggdrasil.themes.actions")

local M = {}

-- how many shades a fading rule walks through, brightest first
M.FADE_STEPS = 6

-- how much of the accent each shade keeps over the background
M.FADE_ALPHA = { 0.95, 0.72, 0.52, 0.36, 0.22, 0.12 }

M.PILL_LEFT = "\u{E0B6}"
M.PILL_RIGHT = "\u{E0B4}"
M.EDGE_TOP = "▄"
M.EDGE_BOTTOM = "▀"
M.MARKER = "▍"

--- The group of one shade of a fading rule.
---@param step integer 1 is the brightest
---@return string
function M.fade_group(step)
  return "YggHudFade" .. step
end

-- the shade of one cell: "out" fades left to right, "in" right to left, "both" from the middle
local function shade(index, length, shape)
  local at = (index - 1) / math.max(1, length - 1)
  if shape == "in" then
    at = 1 - at
  elseif shape == "both" then
    at = math.abs(at - 0.5) * 2
  end
  return math.min(M.FADE_STEPS, math.floor(at * M.FADE_STEPS) + 1)
end

--- Lights a run of cells so it fades into the background, joining neighbor cells of one shade.
---@param text string one character per cell
---@param shape "out"|"in"|"both"
---@return table[] chunks
function M.fade(text, shape)
  local length = vim.fn.strchars(text)
  local chunks = {}
  for index = 1, length do
    local char = vim.fn.strcharpart(text, index - 1, 1)
    local group = M.fade_group(shade(index, length, shape))
    local last = chunks[#chunks]
    if last and last[2] == group then
      last[1] = last[1] .. char
    else
      table.insert(chunks, { char, group })
    end
  end
  return chunks
end

--- A rule of one glyph as wide as asked, fading into the background.
---@param width integer
---@param shape "out"|"in"|"both"
---@param glyph? string "─" by default
---@return table[] chunks
function M.fade_rule(width, shape, glyph)
  if width <= 0 then
    return {}
  end
  return M.fade((glyph or "─"):rep(width), shape)
end

--- Text on a pill with round ends.
---@param text string
---@param hl string the pill's group, its background is the pill
---@param edge_hl string a group whose foreground is the pill's background
---@return table[] chunks
function M.pill(text, hl, edge_hl)
  return {
    { M.PILL_LEFT, edge_hl },
    { text, hl },
    { M.PILL_RIGHT, edge_hl },
  }
end

--- The soft top or bottom edge of a filled card: half cells in the card's color.
---@param width integer
---@param side "top"|"bottom"
---@return string
function M.edge(width, side)
  return (side == "top" and M.EDGE_TOP or M.EDGE_BOTTOM):rep(math.max(0, width))
end

--- A section label led by the accent bar, with an optional note pinned to the right.
---@param text string
---@param width integer
---@param note? string like a count
---@return table[] chunks
function M.label(text, width, note)
  local chunks = {
    { M.MARKER .. " ", "YggHudMarker" },
    { text, "YggHudLabel" },
  }
  if not note or note == "" then
    return chunks
  end
  local used = vim.api.nvim_strwidth(M.MARKER .. " " .. text)
  local gap = width - used - vim.api.nvim_strwidth(note)
  if gap < 2 then
    return chunks
  end
  vim.list_extend(chunks, { { (" "):rep(gap) }, { note, "YggHudDim" } })
  return chunks
end

--- Paints a row of chunks onto a filled surface: every chunk wears the background and the row is
--- padded to the full width, so the card reads as one block.
---@param chunks table[]
---@param width integer
---@param bg string the background group
---@return table[] chunks
function M.fill(chunks, width, bg)
  local out, used = {}, 0
  for _, chunk in ipairs(chunks) do
    local copy = vim.tbl_extend("force", {}, chunk)
    copy.bg = copy.bg or bg
    table.insert(out, copy)
    used = used + vim.api.nvim_strwidth(chunk[1])
  end
  if used < width then
    table.insert(out, { (" "):rep(width - used), bg = bg })
  end
  return out
end

--- The tones a surface is filled with, lifted off the region's background.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@return { card: string, panel: string, ghost: string }
function M.tones(p, blend)
  -- built from overlay0, since some regions keep surface0 almost as dark as the base, and worn in
  -- the base's tone so a card reads as a lighter patch of the page, never a gray one
  local function lifted(alpha)
    return themes.in_tone_of(blend(p.overlay0, p.base, alpha), p.base)
  end
  return { card = lifted(0.3), panel = lifted(0.18), ghost = lifted(0.1) }
end

--- The looks of the modern surface for a region palette.
---@param p table region palette
---@param blend fun(fg: string, bg: string, alpha: number): string
---@return table<string, table>
function M.groups(p, blend)
  local tones = M.tones(p, blend)
  local card, panel, ghost = tones.card, tones.panel, tones.ghost
  local selected = blend(p.yellow, p.base, 0.16)
  local category = blend(p.peach, p.base, 0.18)
  local groups = {
    YggHudCard = { bg = card },
    YggHudCardEdge = { fg = card },
    YggHudGhost = { bg = ghost },
    YggHudGhostEdge = { fg = ghost },
    YggHudSlotEdge = { fg = selected },
    YggHudPanel = { bg = panel },
    YggHudPanelEdge = { fg = panel },
    YggHudPill = { fg = p.base, bg = p.yellow, bold = true },
    YggHudPillEdge = { fg = p.yellow },
    YggHudCategoryPill = { fg = p.peach, bg = category, italic = true },
    YggHudCategoryEdge = { fg = category },
    YggHudMarker = { fg = p.yellow, bold = true },
    YggHudLabel = { fg = p.subtext1, bold = true },
    -- the ends of the plates: the rest ones in the card's tone, the open one in the accent
    YggHudTabEdge = { fg = card },
    YggHudTabSelEdge = { fg = p.yellow },
  }
  for step, alpha in ipairs(M.FADE_ALPHA) do
    groups[M.fade_group(step)] = { fg = blend(p.yellow, p.base, alpha) }
  end
  return groups
end

return M
