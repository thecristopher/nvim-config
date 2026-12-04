-- What moves when Eldentree's names become Yggdrasil's: the names in a folder, the vim.g switches
-- and the lines of other programs' configs that point at the old names. Pure logic only.
local M = {}

M.OLD = "eldentree"
M.NEW = "yggdrasil"

--- The new name for a file or folder Eldentree named, nil when it is not one of them.
---@param name string like "eldentree_results.json" or "Eldentree"
---@return string|nil
function M.renamed(name)
  local lower = name:lower()
  if lower ~= M.OLD and not vim.startswith(lower, M.OLD .. "_") then
    return nil
  end
  local new = name:sub(1, 1) == "E" and "Yggdrasil" or M.NEW
  return new .. name:sub(#M.OLD + 1)
end

--- The renames to do in a folder. A new name already taken is marked `merge`: a folder there gets
--- what it lacks from the old one, a file there wins, since something wrote it under the new name.
---@param entries string[] the names in the folder
---@return { from: string, to: string, merge: boolean }[]
function M.moves(entries)
  local taken = {}
  for _, name in ipairs(entries) do
    taken[name] = true
  end
  local moves = {}
  for _, name in ipairs(entries) do
    local to = M.renamed(name)
    if to then
      table.insert(moves, { from = name, to = to, merge = taken[to] == true })
    end
  end
  return moves
end

--- The children of an old folder to move into its new twin, the ones the new one lacks.
---@param old string[] names inside the old folder
---@param new string[] names inside the new folder
---@return string[]
function M.missing(old, new)
  local present = {}
  for _, name in ipairs(new) do
    present[name] = true
  end
  return vim.tbl_filter(function(name)
    return not present[name]
  end, old)
end

--- The vim.g switches to set from their old names, leaving alone any the config already set
--- under the new one.
---@param old string[] old variable names, like "eldentree_sound"
---@param get fun(name: string): any reads vim.g
---@return table<string, any> values by new name
function M.globals(old, get)
  local values = {}
  for _, name in ipairs(old) do
    local new = M.renamed(name)
    if new and get(new) == nil then
      values[new] = get(name)
    end
  end
  return values
end

--- A config's text with every old name in it pointed at the new one, nil when none was there.
---@param text string
---@param pairs_ { [1]: string, [2]: string }[] old and new pieces, replaced as plain text
---@return string|nil
function M.rewrite(text, pairs_)
  local changed = text
  for _, pair in ipairs(pairs_) do
    changed = table.concat(vim.split(changed, pair[1], { plain = true }), pair[2])
  end
  return changed ~= text and changed or nil
end

-- the lines that point other programs at Eldentree: Ghostty's include and Claude Code's theme
M.GHOSTTY = { { "~/.config/ghostty/eldentree", "~/.config/ghostty/yggdrasil" } }
M.CLAUDE = { { '"custom:eldentree"', '"custom:yggdrasil"' } }

return M
