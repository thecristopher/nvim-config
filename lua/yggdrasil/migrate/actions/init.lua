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

-- on 2026-12-21 Triss became Aelith and Moonrise Towers the Shadowfell
local CAST = { Triss = "Aelith" }
local OLD_WORLD, NEW_WORLD = "elizabeth/moonrise_towers", "elizabeth/shadowfell"
local SPOKEN = { { "Triss", "Aelith" }, { "Moonrise Towers", "The Shadowfell" } }

-- a name or a role's key under its new name, any other text as it was
local function recast(text)
  if CAST[text] then
    return CAST[text]
  end
  local rest = text:sub(#OLD_WORLD + 1)
  if vim.startswith(text, OLD_WORLD) and (rest == "" or rest:sub(1, 1) == "/") then
    return NEW_WORLD .. rest
  end
  return text
end

local function respoken(text)
  for _, pair in ipairs(SPOKEN) do
    text = text:gsub(pair[1], pair[2])
  end
  return text
end

--- A decoded state file with the cast and the worlds under their new names. When both names hold
--- something the old one wins, since it has the longer story.
---@param value any
---@param spoken? boolean whether its texts are lines said out loud, renamed inside too
---@return any
function M.recast(value, spoken)
  if type(value) == "string" then
    return spoken and respoken(recast(value)) or recast(value)
  end
  if type(value) ~= "table" then
    return value
  end
  local out = setmetatable({}, getmetatable(value))
  for key, held in pairs(value) do
    local new = type(key) == "string" and recast(key) or key
    if new ~= key or out[key] == nil then
      out[new] = M.recast(held, spoken)
    end
  end
  return out
end

--- The saved region with its new name.
---@param line string like "2026-12-21 moonrise_towers"
---@return string
function M.recast_region(line)
  return (line:gsub(" moonrise_towers$", " shadowfell"))
end

return M
