-- The backdrop: a scene per franchise (or per character, `terminal.backdrop` in a region's skin) painted with the region's colors and set as Ghostty's
-- background image, behind the editor's body (yggdrasil/terminal clears the body's background so it
-- shows). Rendered once per franchise, region and palette with rsvg-convert into state.
-- vim.g.yggdrasil_backdrop = false turns it off.
local actions = require("yggdrasil.backdrop.actions")

local M = {}

local FOLDER = vim.fn.stdpath("state") .. "/yggdrasil_backdrop"

local rendering = {}

--- Tells whether a backdrop is wanted and can be drawn here.
---@return boolean
function M.wanted()
  return vim.g.yggdrasil_backdrop ~= false and vim.fn.executable("rsvg-convert") == 1
end

-- the character's own scene when its skin names one, the franchise's otherwise, signed in the corner
-- when the skin carries a signature
local function scene()
  local lore = require("yggdrasil.franchise").current()
  local franchise = lore.name
  local named = (lore.skin.terminal or {}).backdrop
  local palette = require("yggdrasil.themes").palette()
  local svg = actions.svg(named or franchise, palette)
  if not svg then
    return nil
  end
  local signature = lore.skin.signature
  if signature then
    local color = require("yggdrasil.signature.actions").color(signature, palette.base)
    local fonts = (lore.skin.terminal or {}).fonts or {}
    svg = actions.signed(svg, signature, color, fonts.italic)
  end
  local region = vim.g.yggdrasil_region or "default"
  return { svg = svg, path = vim.fs.joinpath(FOLDER, actions.file_name(franchise, region, svg)) }
end

local function render(wanted, on_ready)
  if rendering[wanted.path] then
    return
  end
  rendering[wanted.path] = true
  vim.fn.mkdir(FOLDER, "p")
  local source = wanted.path:gsub("%.png$", ".svg")
  require("yggdrasil.utils").write_state(source, vim.split(wanted.svg, "\n"))
  vim.system(
    { "rsvg-convert", "--output", wanted.path, source },
    {},
    vim.schedule_wrap(function(result)
      rendering[wanted.path] = nil
      pcall(vim.fn.delete, source)
      if result.code == 0 then
        on_ready()
      end
    end)
  )
end

--- The PNG of the current backdrop, nil while it renders (on_ready runs once it is on disk) or
--- when the franchise has no scene.
---@param on_ready fun() called after a render finishes
---@return string|nil path
function M.path(on_ready)
  if not M.wanted() then
    return nil
  end
  local wanted = scene()
  if not wanted then
    return nil
  end
  if vim.uv.fs_stat(wanted.path) then
    return wanted.path
  end
  render(wanted, on_ready)
  return nil
end

return M
