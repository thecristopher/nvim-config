-- Public entry points for other Neovim configurations.
local M = {}

M.version = 1

--- Returns setup health without starting any additional modules.
---@return table<string, { ms: number, ok: boolean, error: string? }>
function M.modules()
  return require("yggdrasil.engine").status()
end

--- Returns the supported engine event payloads.
---@return table<string, table<string, string>>
function M.events()
  return require("yggdrasil.events").contracts()
end

--- Observes a documented event without granting permissions or changing its payload.
---@param name string
---@param callback fun(data: table)
---@return fun()
function M.subscribe(name, callback)
  return require("yggdrasil.events").subscribe(name, callback)
end

--- Starts a module that declares live lifecycle support.
---@param name string
---@return boolean, string?
function M.start(name)
  return require("yggdrasil.engine").start(name)
end

--- Stops an opted-in module and releases its owned resources.
---@param name string
---@return boolean, string?
function M.stop(name)
  return require("yggdrasil.engine").stop(name)
end

return M
