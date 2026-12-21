-- Geometry and ornament strokes for character surfaces. Pure logic only.
local M = {}
local fit = require("yggdrasil.ui.text").fit

local MOTIFS = {
  scan = { left = "▰ ", center = "╋", right = " ▱", line = "─", reveal = "left" },
  seal = { left = "╰─ ", center = "◇", right = " ─╯", line = "─", reveal = "center" },
  bloom = {
    left = "╰╴ ",
    center = "\u{F025A}",
    right = " ╶╯",
    line = "─",
    reveal = "center",
  },
  hex = {
    left = "╲╱ ",
    center = "\u{F0AC9}",
    right = " ╲╱",
    line = "━",
    reveal = "center",
  },
  rift = { left = "╱ ", center = "╱", right = " ╱╱", line = "━", reveal = "right" },
  strike = { left = "╶─ ", center = "✦", right = " ━╸", line = "─", reveal = "left" },
  slash = { left = "╱╱ ", center = "╱", right = " ╱╱", line = "━", reveal = "right" },
  wings = { left = "╲╲ ", center = "◇", right = " ╱╱", line = "─", reveal = "center" },
  ember = {
    left = "┗━ ",
    center = "\u{F0238}",
    right = " ━┛",
    line = "━",
    reveal = "left",
  },
}
M.MOTIFS = MOTIFS

--- Returns a complete stroke and the cell range lit by its entrance.
---@param surface table
---@param width integer
---@param progress number
---@return string, integer, integer first and last lit cells, last exclusive
function M.stroke(surface, width, progress)
  width = math.max(1, width)
  local motif = MOTIFS[surface.motif] or MOTIFS.seal
  local center = surface.mark or motif.center
  local room = width - vim.fn.strdisplaywidth(motif.left .. center .. motif.right)
  local left = math.max(0, math.floor(room / 2))
  local right = math.max(0, room - left)
  local text =
    fit(motif.left .. motif.line:rep(left) .. center .. motif.line:rep(right) .. motif.right, width)
  local cells = vim.fn.strdisplaywidth(text)
  local lit = math.floor(cells * math.max(0, math.min(1, progress)) + 0.5)
  local start = motif.reveal == "right" and (cells - lit) or 0
  if motif.reveal == "center" then
    start = math.floor((cells - lit) / 2)
  end
  return text, start, start + lit
end

--- Fits a surface's eyebrow and preserves every original message line below it.
---@param lines string[]
---@param caption string
---@param width integer
---@param surface table
---@return string[]
function M.lines(lines, caption, width, surface)
  local header = fit((surface.mark or "◇") .. "  " .. caption, width)
  local pad = surface.align == "center"
      and math.max(0, math.floor((width - vim.fn.strdisplaywidth(header)) / 2))
    or (surface.align == "right" and math.max(0, width - vim.fn.strdisplaywidth(header)) or 0)
  local rail = M.stroke(surface, width, 1)
  local result = { (" "):rep(pad) .. header, rail }
  vim.list_extend(result, lines)
  return result
end

--- Chooses a notification's inner width within its notifier and terminal limits.
---@param lines string[]
---@param caption string
---@param columns integer
---@param maximum number notifier width limit, cells or fraction
---@return integer
function M.width(lines, caption, columns, maximum)
  local limit = maximum < 1 and math.floor(columns * maximum) or maximum
  local wanted = math.max(28, vim.fn.strdisplaywidth(caption) + 5)
  for _, line in ipairs(lines) do
    wanted = math.max(wanted, vim.fn.strdisplaywidth(line))
  end
  return math.max(1, math.min(wanted, limit - 4, columns - 6))
end

--- Places an entering panel without leaving the screen or changing its final bounds.
---@param target table
---@param surface table
---@param progress number
---@param columns integer
---@param rows integer
---@return table
function M.entrance(target, surface, progress, columns, rows)
  local place = vim.deepcopy(target)
  local remaining = 1 - math.max(0, math.min(1, progress))
  local motif = surface.motif
  if motif == "seal" or motif == "bloom" or motif == "hex" or motif == "wings" then
    place.width = math.max(1, target.width - math.floor(target.width * 0.18 * remaining))
    place.col = target.col + math.floor((target.width - place.width) / 2)
  else
    place.col = target.col + math.floor(5 * remaining)
    place.row = target.row
      + math.floor(((motif == "slash" or motif == "rift") and 2 or 0) * remaining)
  end
  place.col = math.max(0, math.min(place.col, columns - place.width - 2))
  place.row = math.max(0, math.min(place.row, rows - place.height - 2))
  return place
end

--- Returns a responsive command popup with a character's own position and spacing.
---@param surface table
---@param columns integer
---@param rows integer
---@return table
function M.cmdline(surface, columns, rows)
  local padding = surface.motif == "scan" and 0 or 1
  return {
    position = { row = tostring(surface.command_row or 40) .. "%", col = "50%" },
    size = {
      min_width = math.max(1, math.min(surface.command_width or 60, columns - 8)),
      width = "auto",
    },
    border = { style = surface.border or "rounded", padding = { rows < 20 and 0 or padding, 2 } },
  }
end

local function readable(fg, bg, text, contrast)
  local colors = require("yggdrasil.themes.actions")
  for step = 0, 100 do
    local lifted = colors.blend(text, fg, step / 100)
    if colors.contrast(lifted, bg) >= contrast then
      return lifted
    end
  end
  return text
end

--- Tints floating surfaces and keeps text and semantic state colors readable.
---@param palette table
---@param surface table
---@return table
function M.groups(palette, surface)
  local colors = require("yggdrasil.themes.actions")
  local primary = palette[surface.accent] or palette.yellow
  local secondary = palette[surface.secondary] or primary
  local bg = palette.panel or colors.blend(primary, palette.mantle, 0.065)
  local accent = readable(primary, bg, palette.text, 4.5)
  local quiet = readable(secondary, bg, palette.text, 3)
  local result = {
    NormalFloat = { fg = palette.text, bg = bg },
    FloatBorder = { fg = quiet, bg = bg },
    FloatTitle = { fg = accent, bg = bg, bold = true },
    FloatFooter = { fg = palette.subtext1, bg = bg },
    NoiceCmdlinePopup = { fg = palette.text, bg = bg },
    NoiceCmdlinePopupBorder = { fg = accent, bg = bg },
    YggSurfaceBody = { fg = palette.text, bg = bg },
    YggSurfaceCaption = { fg = accent, bg = bg, bold = true },
    YggSurfaceAccent = { fg = accent, bg = bg, bold = true },
    YggSurfaceQuiet = { fg = quiet, bg = bg },
    YggSurfaceFooter = { fg = palette.subtext1, bg = bg, italic = true },
    YggConditionFine = { fg = primary, bg = palette.surface0, bold = true },
    YggConditionChanged = { fg = secondary, bg = palette.surface0, bold = true },
    YggConditionSaved = { fg = palette.green, bg = palette.surface0, bold = true },
    YggConditionWarning = { fg = palette.peach, bg = palette.surface0, bold = true },
    YggConditionError = { fg = palette.red, bg = palette.surface0, bold = true },
  }
  for level, color in pairs({ Error = palette.red, Warn = palette.peach, Info = primary }) do
    result["YggSurface" .. level] =
      { fg = readable(color, bg, palette.text, 4.5), bg = bg, bold = true }
  end
  return result
end

--- Resolves buffer state with diagnostic severity taking precedence over save feedback.
---@param errors integer
---@param warnings integer
---@param modified boolean
---@param saved boolean
---@return string
function M.condition(errors, warnings, modified, saved)
  if errors > 0 then
    return "error"
  end
  if warnings > 0 then
    return "warning"
  end
  if modified then
    return "changed"
  end
  return saved and "saved" or "fine"
end

local STATES = {
  fine = { fill = 5, word = "READY", group = "YggConditionFine" },
  changed = { fill = 3, word = "EDIT", group = "YggConditionChanged" },
  saved = { fill = 5, word = "SAVED", group = "YggConditionSaved" },
  warning = { fill = 2, word = "CAUTION", group = "YggConditionWarning" },
  error = { fill = 1, word = "DANGER", group = "YggConditionError" },
}

--- Draws a compact condition instrument in the character's visual language.
---@param surface table
---@param state string
---@param progress number save animation progress
---@param compact? boolean omit the label in narrow statuslines
---@return string, string text and highlight group
function M.instrument(surface, state, progress, compact)
  local reading = STATES[state] or STATES.fine
  local mark = surface.mark or "◇"
  local fill = state == "saved" and math.max(1, math.ceil(5 * progress)) or reading.fill
  local arm = fill > 2 and 2 or 1
  local instruments = {
    scan = "[" .. ("▰"):rep(fill) .. ("▱"):rep(5 - fill) .. "]",
    seal = "╴" .. ("─"):rep(arm) .. mark .. ("─"):rep(arm) .. "╶",
    bloom = "╰" .. ("─"):rep(arm) .. mark .. ("─"):rep(arm) .. "╯",
    hex = "╲" .. ("━"):rep(arm) .. mark .. ("━"):rep(arm) .. "╱",
    rift = ("╱"):rep(arm) .. mark .. ("╱"):rep(arm),
    strike = mark .. ("━"):rep(fill) .. "╸",
    slash = ("╱"):rep(fill),
    wings = ("╲"):rep(arm) .. " " .. mark .. " " .. ("╱"):rep(arm),
    ember = "┗" .. ("━"):rep(fill) .. "┛",
  }
  local word = (surface.states or {})[state] or reading.word
  return (instruments[surface.motif] or mark) .. (compact and "" or (" " .. word)), reading.group
end

return M
