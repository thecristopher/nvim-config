-- Pure rules of the editing keys, kept apart so they can be tested without typing.
local M = {}

-- the register Vim names on its own, which follows 'clipboard'
local function unnamed(clipboard)
  if clipboard:find("unnamedplus", 1, true) then
    return "+"
  end
  return clipboard:find("unnamed", 1, true) and "*" or '"'
end

--- The keys of a delete or change that keeps the clipboard, unless a register was named for it.
--- With the system clipboard as the unnamed register, "+ reads the same as no register at all.
---@param key string x, X, c or C
---@param register string v:register while the key runs
---@param clipboard string the 'clipboard' option
---@return string
function M.throw_away(key, register, clipboard)
  if register == unnamed(clipboard) then
    return '"_' .. key
  end
  return key
end

return M
