-- The backdrop: a scene per franchise (or per character, `terminal.backdrop` in a region's skin) painted with the region's colors and set as Ghostty's
-- background image, behind the editor's body (yggdrasil/terminal clears the body's background so it
-- shows). Rendered once per franchise, region and palette with rsvg-convert into state.
-- vim.g.yggdrasil_backdrop = false turns it off.
local actions = require("yggdrasil.backdrop.actions")

local M = {}

local FOLDER = vim.fn.stdpath("state") .. "/yggdrasil_backdrop"

local rendering = {}
-- the ones rsvg-convert could not draw, so nobody waits for them again
local failed = {}

--- Tells whether a backdrop is wanted and can be drawn here.
---@return boolean
function M.wanted()
  return vim.g.yggdrasil_backdrop ~= false and vim.fn.executable("rsvg-convert") == 1
end

-- the character's own scene when its skin names one, the franchise's otherwise
local function scene()
  local lore = require("yggdrasil.franchise").current()
  local franchise = lore.name
  local named = (lore.skin.terminal or {}).backdrop
  local palette = require("yggdrasil.themes").palette()
  local svg = actions.svg(named or franchise, palette)
  if not svg then
    return nil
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
  -- each nvim draws into files of its own and the finished image takes its place in one step, so
  -- Ghostty never reads half of one that two nvims render at once
  local staged = ("%s.%d"):format(wanted.path, vim.fn.getpid())
  local source, image = staged .. ".svg", staged .. ".tmp"
  require("yggdrasil.utils").write_state(source, vim.split(wanted.svg, "\n"))
  vim.system(
    { "rsvg-convert", "--format", "png", "--output", image, source },
    {},
    vim.schedule_wrap(function(result)
      rendering[wanted.path] = nil
      pcall(vim.fn.delete, source)
      if result.code ~= 0 or not vim.uv.fs_rename(image, wanted.path) then
        failed[wanted.path] = true
        pcall(vim.fn.delete, image)
      end
      on_ready()
    end)
  )
end

--- The PNG of the current backdrop, nil while it renders (on_ready runs once that ends) or when there
--- is none to show.
---@param on_ready fun() called after a render finishes, whether it could be drawn or not
---@return string|nil path
---@return boolean rendering whether it is worth waiting for on_ready
function M.path(on_ready)
  if not M.wanted() then
    return nil, false
  end
  local wanted = scene()
  if not wanted or failed[wanted.path] then
    return nil, false
  end
  if vim.uv.fs_stat(wanted.path) then
    return wanted.path, false
  end
  render(wanted, on_ready)
  return nil, true
end

--- Deletes the renders of long gone palettes, only the files this module writes in its own folder and
--- never the ones in use.
---@param in_use string[] paths Ghostty shows or is about to
function M.prune(in_use)
  local files = {}
  for _, name in ipairs(require("yggdrasil.utils").list_dir(FOLDER)) do
    local stat = vim.uv.fs_lstat(vim.fs.joinpath(FOLDER, name))
    if stat and stat.type == "file" then
      files[#files + 1] = { name = name, at = stat.mtime.sec }
    end
  end
  local kept = vim.tbl_map(vim.fs.basename, in_use)
  for _, name in ipairs(actions.stale(files, kept, os.time())) do
    vim.uv.fs_unlink(vim.fs.joinpath(FOLDER, name))
  end
end

return M
