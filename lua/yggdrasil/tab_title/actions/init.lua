-- The terminal tab's title: the project and its branch, so each tab tells which project its nvim
-- holds. Pure logic only.
local M = {}

-- two spaces read as a gap in a tab, a slash or a dash could belong to the branch
M.SEPARATOR = "  "

--- The title for a tab: the repo's folder and its branch, or the working folder outside a repo.
---@param root string|nil the git repo, nil outside of one
---@param branch string|nil the checked out branch, nil when detached or unknown
---@param cwd string the working directory
---@return string
function M.title(root, branch, cwd)
  local name = vim.fs.basename(root or cwd)
  if name == "" then
    name = cwd
  end
  if root and branch then
    return name .. M.SEPARATOR .. branch
  end
  return name
end

--- Escapes a title for 'titlestring', where % starts an item.
---@param title string
---@return string
function M.escape(title)
  return (title:gsub("%%", "%%%%"))
end

return M
