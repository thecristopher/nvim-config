-- The style a formatter gets when a project says nothing about its own. Flags on the command line win
-- over the project's config, so they are only passed where there is none.
local M = {}

local STYLUA_CONFIGS = { "stylua.toml", ".stylua.toml", ".editorconfig" }
local SHFMT_CONFIGS = { ".editorconfig" }

local function configured(folder, names)
  return vim.fs.find(names, { path = folder, upward = true, type = "file" })[1] ~= nil
end

--- Two spaces for Lua, unless the project has a style.
---@param folder string where the file lives
---@return string[] args for stylua
function M.stylua_args(folder)
  if configured(folder, STYLUA_CONFIGS) then
    return {}
  end
  return { "--indent-type", "Spaces", "--indent-width", "2" }
end

--- Two spaces and indented cases for shell scripts, unless the project has a style.
---@param folder string where the file lives
---@return string[] args for shfmt
function M.shfmt_args(folder)
  if configured(folder, SHFMT_CONFIGS) then
    return {}
  end
  return { "-i", "2", "-ci" }
end

return M
