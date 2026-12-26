-- Turns a franchise skin into what each component expects. Pure logic only.
local M = {}

--- Resolves a character's presentation with shared timings and popup placement.
---@param skin table
---@return table
function M.presentation(skin)
  return M.for_region({
    chrome = {},
    motion = { mode_ms = 150, fade_ms = 220, save_ms = 740, easing = "out_cubic" },
    notify = { title_pos = "center" },
    banners = {},
  }, skin.presentation)
end

local SECTIONS = {
  pointed = { left = "\u{E0B0}", right = "\u{E0B2}" },
  round = { left = "\u{E0B4}", right = "\u{E0B6}" },
  slant = { left = "\u{E0BC}", right = "\u{E0BA}" },
  flat = { left = "│", right = "│" },
}

-- the thin line between two pieces of one section, cut at the same angle as the section's own edge
local COMPONENTS = {
  pointed = { left = "\u{E0B1}", right = "\u{E0B3}" },
  round = { left = "\u{E0B5}", right = "\u{E0B7}" },
  slant = { left = "\u{E0BD}", right = "\u{E0BB}" },
  flat = { left = "│", right = "│" },
}

--- Shapes the statusline from a character's surface, its sections and the lines inside them alike.
---@param skin table changed in place
---@param enabled boolean
---@return table
function M.shaped(skin, enabled)
  local surface = (skin.presentation or {}).surface or {}
  local section = enabled and SECTIONS[surface.separators]
  if section then
    skin.statusline = M.for_region(
      skin.statusline or {},
      { section = section, component = COMPONENTS[surface.separators] }
    )
  end
  return skin
end

--- Returns the toggleterm name for a border, which calls rounded "curved".
---@param border string
---@return string
function M.toggleterm_border(border)
  return border == "rounded" and "curved" or border
end

--- Wraps a float title in the franchise's ornaments.
---@param title string
---@param skin table franchise skin
---@return string
function M.ornate(title, skin)
  local ornament = skin.ornament or { "", "" }
  return ornament[1] .. title .. ornament[2]
end

--- Returns the glyph for a level, a glyph the caller already chose winning over the skin's.
---@param icons table<string, string>|nil skin.icons
---@param level string "error", "warn", "info", "hint", "debug" or "trace"
---@param given string|nil glyph the notification brought, "" or nil when it brought none
---@return string
function M.level_icon(icons, level, given)
  if given and given ~= "" then
    return given
  end
  return (icons or {})[level] or ""
end

--- Builds the listchars option from the skin's glyphs.
---@param glyphs table skin.glyphs
---@return table<string, string>
function M.listchars(glyphs)
  return { tab = glyphs.list.tab, trail = glyphs.list.trail, nbsp = glyphs.list.nbsp }
end

--- Builds the fillchars option from the skin's glyphs: folds, the diff filler, the lines between
--- windows and the mark past the end of the buffer.
---@param glyphs table skin.glyphs
---@return table<string, string>
function M.fillchars(glyphs)
  return {
    foldopen = glyphs.fold.open,
    foldclose = glyphs.fold.close,
    foldsep = " ",
    fold = " ",
    diff = glyphs.diff,
    eob = glyphs.eob or " ",
    vert = glyphs.split and glyphs.split.vert or "│",
    horiz = glyphs.split and glyphs.split.horiz or "─",
  }
end

--- Builds which-key's icons from the skin's glyphs. Groups wear only the icon the leader map gives
--- them: a mark repeated on every one of them says nothing, and nil would bring which-key's own "+".
---@param glyphs table skin.glyphs
---@return { breadcrumb: string, separator: string, group: string }
function M.which_key_icons(glyphs)
  return {
    breadcrumb = glyphs.keys.breadcrumb,
    separator = glyphs.keys.separator,
    group = "",
  }
end

--- Forgets the opts lazy.nvim resolved for a plugin, so its opts function runs again and reads the
--- skin of the franchise in use instead of the one the plugin first loaded with.
---@param plugin table|nil a lazy.nvim plugin spec
function M.forget_resolved_opts(plugin)
  local cache = plugin and plugin._ and plugin._.cache
  if cache then
    cache.opts = nil
  end
end

--- Builds vim.diagnostic sign text from the skin, keyed by severity.
---@param signs { error: string, warn: string, hint: string, info: string }
---@param severity table vim.diagnostic.severity
---@return table<integer, string>
function M.sign_text(signs, severity)
  return {
    [severity.ERROR] = signs.error,
    [severity.WARN] = signs.warn,
    [severity.HINT] = signs.hint,
    [severity.INFO] = signs.info,
  }
end

--- A skin with a region's own pieces laid over its franchise's. Maps merge key by key, lists and
--- plain values are replaced whole, so a three frame spinner never mixes with a four frame one.
---@param base table the franchise skin
---@param overrides table|nil the region's skin, only the pieces it changes
---@return table skin a new table, base and overrides stay untouched
function M.for_region(base, overrides)
  local dressed = vim.deepcopy(base)
  for key, value in pairs(overrides or {}) do
    local below = dressed[key]
    local both_maps = type(value) == "table"
      and type(below) == "table"
      and not vim.islist(value)
      and not vim.islist(below)
    dressed[key] = both_maps and M.for_region(below, value) or vim.deepcopy(value)
  end
  return dressed
end

--- A skin wearing its signature (`skin.signature`) over whatever its region chose: the monogram
--- leads every title and the kiss marks every cleared room, so she shows whoever she is there
--- on every stage. A skin without one comes back as it was.
---@param skin table a dressed skin, changed in place
---@return table skin
function M.signed(skin)
  local signature = skin.signature
  if not signature then
    return skin
  end
  local ornament = skin.ornament or { "", "" }
  skin.ornament = { signature.monogram .. " ", ornament[2] }
  skin.tree = vim.tbl_extend("force", skin.tree or {}, { cleared = signature.kiss })
  return skin
end

return M
