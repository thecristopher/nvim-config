-- The Yggdrasil engine in one call: sets up every core module in the order they need each other.
-- This config calls it from init.lua, and another config can call it with `only` or `skip` to take
-- the pieces it wants, see docs/guide.md#engine-reference.
local modules = require("yggdrasil.modules")

local M = {}

local function report(name, err)
  vim.schedule(function()
    vim.notify(("yggdrasil.%s failed to set up:\n%s"):format(name, err), vim.log.levels.ERROR, {
      title = "Yggdrasil",
    })
  end)
end

--- Sets up the engine's modules, every one unless `only` or `skip` say otherwise.
---@param opts YggdrasilModuleOpts|nil
function M.setup(opts)
  opts = opts or {}
  local engine = require("yggdrasil.engine")
  engine.setup()
  -- before any module reads its state or its switches under the new names
  local migrated, problem = pcall(require("yggdrasil.migrate").run)
  if not migrated then
    report("migrate", problem)
  end
  local unknown =
    modules.unknown(vim.list_extend(vim.list_extend({}, opts.only or {}), opts.skip or {}))
  if #unknown > 0 then
    report("setup", "unknown modules: " .. table.concat(unknown, ", "))
  end
  -- one module failing should not leave the editor without the rest
  for _, name in ipairs(modules.selected(opts)) do
    local ok, err = engine.load(name)
    if not ok then
      report(name, err)
    end
  end
  engine.mark("Setup")
end

return M
