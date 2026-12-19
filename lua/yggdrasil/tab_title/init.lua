-- Names the terminal tab after the project and its branch, so with one nvim per project in its own
-- Ghostty tab each tab says which one it holds. The branch is read from .git/HEAD, never a git
-- process, since it is checked on every buffer enter.
local actions = require("yggdrasil.tab_title.actions")

local M = {}

-- the repo only changes with the working directory, so finding it upward is not repeated per buffer
local root

local function find_root()
  root = require("yggdrasil.repos").root()
end

--- Sets the title from the current project and branch, writing it only when it changed.
function M.refresh()
  local branch = root and require("yggdrasil.repos").branch(root)
  local title = actions.escape(actions.title(root, branch, vim.fn.getcwd()))
  if vim.o.titlestring ~= title then
    vim.o.titlestring = title
  end
end

function M.setup()
  vim.o.title = true
  find_root()
  M.refresh()
  local group = vim.api.nvim_create_augroup("yggdrasil_tab_title", { clear = true })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      find_root()
      M.refresh()
    end,
  })
  -- a checkout from nvim restores the branch's buffers, one from a shell is seen on focus
  vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained", "TermLeave" }, {
    group = group,
    callback = M.refresh,
  })
end

return M
