-- Dresses every component in the franchise's skin: float borders through winborder, the cursor's
-- shapes, the gutter signs, the small marks of every plugin (yggdrasil/skin/glyphs), lualine separators
-- and bufferline tabs. Runs at startup and again on :Franchise.
local actions = require("yggdrasil.skin.actions")

local M = {}

--- Returns the skin of the franchise in use.
---@return table
function M.current()
  return require("yggdrasil.franchise").current().skin
end

--- Returns the active character's popup and animation settings.
---@return table
function M.presentation()
  local presentation = actions.presentation(M.current())
  if vim.g.yggdrasil_character_ui == false then
    presentation.surface = nil
  end
  return presentation
end

--- Returns the franchise's chrome words with the character's own vocabulary.
---@return table
function M.chrome()
  return actions.for_region(
    require("yggdrasil.franchise").current().chrome,
    M.presentation().chrome
  )
end

--- Returns the border every float should wear.
---@return string
function M.border()
  local surface = M.presentation().surface or {}
  return surface.border or M.current().border
end

--- Wraps a float title in the franchise's ornaments.
---@param title string
---@return string
function M.title(title)
  return actions.ornate(title, M.current())
end

--- Returns the franchise's glyph for a diagnostic or notification level.
---@param level string "error", "warn", "info", "hint", "debug" or "trace"
---@param given string|nil a glyph already chosen, which wins when it is not empty
---@return string
function M.icon(level, given)
  return actions.level_icon(M.current().icons, level, given)
end

--- Returns the mark of a buffer with unsaved changes, the same in the tabs, the tree and the statusline.
---@return string
function M.unsaved()
  return require("yggdrasil.franchise.universe").current().modified or M.current().combat.relic
end

--- Returns the skin's small marks: guides, whitespace, folds, prompt, which-key, scrollbar, spinner.
---@return table
function M.glyphs()
  return M.current().glyphs
end

local function apply_signs()
  local severity = vim.diagnostic.severity
  vim.diagnostic.config({
    signs = { text = actions.sign_text(M.current().signs, severity) },
    float = { border = M.border(), source = "if_many", header = "", prefix = "" },
  })
end

-- a plugin already set up rebuilds from its spec, which reads the new skin
local function resetup(plugin, module)
  if not package.loaded[module] then
    return
  end
  local ok, config = pcall(require, "lazy.core.config")
  if not ok or not config.spec.plugins[plugin] then
    return
  end
  local spec = config.spec.plugins[plugin]
  -- lazy keeps the opts it resolved the first time, which still hold the old franchise's skin
  actions.forget_resolved_opts(spec)
  local opts = require("lazy.core.plugin").values(spec, "opts", false)
  pcall(function()
    require(module).setup(opts)
  end)
end

--- Applies the skin of the franchise in use to everything that can change live.
function M.apply()
  vim.o.winborder = M.border()
  if vim.fn.exists("+pumborder") == 1 then
    vim.o.pumborder = M.border()
  end
  vim.o.guicursor = require("yggdrasil.themes.actions").guicursor(M.current().cursor)
  apply_signs()
  require("yggdrasil.skin.glyphs").apply(M.glyphs())
  resetup("lualine.nvim", "lualine")
  resetup("bufferline.nvim", "bufferline")
end

-- every franchise's skin as its lore wrote it, before any region dressed it
local pristine = {}
-- the franchise and region the skin is dressed for, so the same region is never dressed twice
local dressed_for
local set_up = false

--- Dresses the franchise's skin for a region, laying the region's own pieces (its `skin` table) over
--- the franchise's and its signature over both. The lore's skin table is filled in place, so every module that holds it reads the
--- region's pieces, and the sigils are worn again on the result.
---@param region table the region in use
function M.follow_region(region)
  local lore = require("yggdrasil.franchise").current()
  local key = lore.name .. ":" .. region.name
  if dressed_for == key then
    return
  end
  dressed_for = key
  pristine[lore.name] = pristine[lore.name] or vim.deepcopy(lore.skin)
  local dressed = actions.signed(actions.for_region(pristine[lore.name], region.skin))
  actions.shaped(dressed, vim.g.yggdrasil_character_ui ~= false)
  for name in pairs(lore.skin) do
    lore.skin[name] = nil
  end
  for name, value in pairs(dressed) do
    lore.skin[name] = value
  end
  require("yggdrasil.sigils").wear(lore.skin)
  if set_up then
    M.apply()
  end
end

function M.setup()
  set_up = true
  M.follow_region(require("yggdrasil.themes").current())
  M.apply()
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("yggdrasil_skin", { clear = true }),
    pattern = "YggdrasilFranchise",
    callback = M.apply,
  })
end

return M
