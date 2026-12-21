-- The command line popup in the franchise's words and glyphs, renamed on every franchise switch.
local actions = require("yggdrasil.chrome.actions")

local M = {}

---The noice cmdline formats for the franchise in use.
---@return table<string, table>
function M.formats()
  local lore = require("yggdrasil.franchise").current()
  return actions.cmdline_formats(
    require("yggdrasil.skin").chrome(),
    lore.skin.cmdline,
    lore.skin.ornament or { "", "" }
  )
end

--- Returns the character's command popup geometry and opaque surface colors.
---@return table
function M.view()
  local skin = require("yggdrasil.skin")
  local surface = skin.presentation().surface
  local view = surface
      and require("yggdrasil.chrome.actions.surface").cmdline(surface, vim.o.columns, vim.o.lines)
    or {
      position = { row = "40%", col = "50%" },
      size = { min_width = math.max(1, math.min(60, vim.o.columns - 8)), width = "auto" },
      border = { style = skin.border(), padding = { 0, 1 } },
    }
  view.win_options = {
    winblend = 0,
    winhighlight = "NormalFloat:NoiceCmdlinePopup,FloatBorder:NoiceCmdlinePopupBorder",
  }
  return view
end

local function update_views(options)
  options.views = options.views or {}
  options.views.cmdline_popup =
    vim.tbl_deep_extend("force", options.views.cmdline_popup or {}, M.view())
  local views = package.loaded["noice.view"]
  for _, entry in ipairs(views and views._views or {}) do
    if entry.opts.view == "cmdline_popup" then
      entry.view._view_opts = vim.tbl_deep_extend("force", entry.view._view_opts, M.view())
    end
  end
end

-- noice expands its formats once at setup and its routes point at the same tables, so they are
-- changed in place: the next show builds a new popup from them
local function apply()
  local ok, config = pcall(require, "noice.config")
  if not ok or not (config.options.cmdline and config.options.cmdline.format) then
    return
  end
  local border = require("yggdrasil.skin").border()
  for name, fresh in pairs(M.formats()) do
    local format = config.options.cmdline.format[name]
    if format and format.opts and format.opts.border then
      format.icon = fresh.icon
      format.opts.border.text = format.opts.border.text or {}
      format.opts.border.text.top = fresh.title
      format.opts.border.style = border
    end
  end
  update_views(config.options)
end

function M.setup(group)
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = apply })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilFranchise", "YggdrasilRegionSettled" },
    callback = apply,
  })
end

return M
