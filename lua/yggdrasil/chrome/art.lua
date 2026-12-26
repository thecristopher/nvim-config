--- Maps the current region and daylight palette to editor highlights.
local M = {}
local colors = require("yggdrasil.themes.actions")
local blend = colors.blend
local accent

--- Tints the active line while keeping the stronger insert cue.
---@param background string
---@return string
function M.line(background)
  return accent and blend(accent, background, 0.025) or background
end

--- Builds editor colors from the same palette used by the HUD.
---@param region table
---@return table
function M.groups(region)
  local p = region.palette
  local style = region.editor or {}
  local cursor = p[style.cursor] or p.yellow
  local scope = p[style.indent] or cursor
  local selection = p[style.selection] or p.rosewater
  local t = colors.derive(p)
  local result = {
    Cursor = { fg = p.base, bg = cursor, bold = true },
    CursorLine = { bg = p.cursorline or blend(cursor, t.cursorline, 0.025) },
    Visual = { bg = colors.readable_tint(selection, p.base, 0.24, t.comment) },
    VisualNOS = { link = "Visual" },
    Search = { bg = blend(t.search, p.base, 0.22), fg = p.text },
    CurSearch = { bg = t.search, fg = p.base, bold = true },
    YggIndentScope = { fg = blend(scope, p.base, 0.73) },
    SnacksIndent = { fg = blend(scope, p.base, 0.14) },
    YggInstinct = { fg = p.subtext1, bg = p.surface0 },
    YggInstinctKey = { fg = cursor, bg = p.surface0, bold = true },
    YggTreeQuiet = { fg = p.overlay2 },
    NeoTreeCursorLine = { bg = blend(p.yellow, t.panel, 0.12), bold = true },
    TreesitterContextBottom = { underline = true, sp = blend(scope, p.base, 0.32) },
    DropBarIconUISeparator = { fg = p.overlay1 },
    YggCodexEdge = { fg = p.sky, bg = p.base },
    YggClaudeDraft = { fg = p.peach, bg = p.mantle },
    YggCodexDraft = { fg = p.sky, bg = p.mantle },
  }
  for i = 1, 4 do
    result["YggTreePath" .. i] = { fg = blend(cursor, p.overlay1, i / 4), bold = i >= 3 }
  end
  for severity, color in pairs({ Error = p.red, Warn = p.peach, Info = p.blue, Hint = p.teal }) do
    result["DiagnosticUnderline" .. severity] = { undercurl = true, sp = color }
  end
  local surface = ((region.skin or {}).presentation or {}).surface
  if surface and vim.g.yggdrasil_character_ui ~= false then
    result = vim.tbl_extend(
      "force",
      result,
      require("yggdrasil.chrome.actions.surface").groups(p, surface)
    )
  end
  return result
end

local function paint()
  local region = require("yggdrasil.themes").current()
  local groups = M.groups(region)
  accent = not region.palette.cursorline and groups.Cursor.bg or nil
  for name, attrs in pairs(groups) do
    vim.api.nvim_set_hl(0, name, attrs)
  end
end

--- Refreshes the editor when the region finishes changing.
---@param group integer
function M.setup(group)
  paint()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = paint })
  vim.api.nvim_create_autocmd(
    "User",
    { group = group, pattern = "YggdrasilRegionSettled", callback = paint }
  )
end
return M
