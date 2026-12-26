-- Runs nvim-lint over the current buffer with the linters that can run here, on save and from
-- <leader>cl alike.
local actions = require("yggdrasil.lint.actions")

local M = {}

local function is_installed(name)
  local linter = require("lint").linters[name]
  if type(linter) == "function" then
    linter = linter()
  end
  local cmd = type(linter) == "table" and linter.cmd or name
  if type(cmd) == "function" then
    cmd = cmd()
  end
  return vim.fn.executable(cmd) == 1
end

local function has_config(files)
  return vim.fs.find(files, { upward = true, path = vim.fn.expand("%:p:h") })[1] ~= nil
end

--- Lints the current buffer, skipping special buffers and linters missing here.
function M.run()
  if not vim.bo.modifiable or vim.bo.filetype == "bigfile" then
    return
  end
  local lint = require("lint")
  local names = lint.linters_by_ft[vim.bo.filetype] or {}
  lint.try_lint(actions.runnable(names, is_installed, has_config), { ignore_errors = true })
end

return M
