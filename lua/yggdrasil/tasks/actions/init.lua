-- Task commands are argv arrays. Nothing runs when a project is opened.
local M = {}
M.OUTPUT_LIMIT = 65536

--- Validates a task's argument list without interpreting it as shell syntax.
---@param argv any
---@return boolean
function M.valid(argv)
  if type(argv) ~= "table" or not vim.islist(argv) or #argv == 0 then
    return false
  end
  for _, arg in ipairs(argv) do
    if type(arg) ~= "string" or arg:find("\0", 1, true) then
      return false
    end
  end
  return argv[1] ~= ""
end

--- Detects common tasks and applies explicitly configured commands last.
---@param exists fun(path: string): boolean
---@param manifest table?
---@param configured table?
---@return table<string, string[]>
function M.commands(exists, manifest, configured)
  local tasks = {
    test = require("yggdrasil.trial.actions").detect(exists),
  }
  local scripts = manifest and manifest.scripts
  if exists("package.json") and type(scripts) == "table" then
    for _, name in ipairs({ "build", "lint", "typecheck", "start", "dev" }) do
      if type(scripts[name]) == "string" then
        tasks[name] = { "npm", "run", name }
      end
    end
  elseif exists("Cargo.toml") then
    tasks.build = { "cargo", "build" }
    tasks.lint = { "cargo", "clippy" }
  elseif exists("go.mod") then
    tasks.build = { "go", "build", "./..." }
    tasks.lint = { "go", "vet", "./..." }
  end
  for name, argv in pairs(type(configured) == "table" and configured or {}) do
    if type(name) == "string" and name:match("^[%w_-]+$") and M.valid(argv) then
      tasks[name] = vim.deepcopy(argv)
    end
  end
  return tasks
end

--- Appends an output chunk while retaining only a bounded tail.
---@param previous string
---@param chunk string
---@return string
function M.append(previous, chunk)
  return (previous .. chunk):sub(-M.OUTPUT_LIMIT)
end

return M
