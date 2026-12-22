-- A role can bring its own lines and continuity rules without changing the director.
local M = {}
local cast = {}

local function lines(value)
  if type(value) ~= "table" then
    return false
  end
  for key, line in pairs(value) do
    if type(key) ~= "string" or type(line) ~= "string" then
      return false
    end
  end
  return true
end

--- Registers trusted lore supplied by a configuration, not by a project.
---@param spec table
---@return boolean, string?
function M.register(spec)
  if type(spec) ~= "table" or type(spec.name) ~= "string" or spec.name == "" then
    return false, "A story needs a character name"
  end
  if cast[spec.name] then
    return false, "Story already registered"
  end
  if not lines(spec.writing or {}) or not lines(spec.scenes or {}) then
    return false, "Story lines must be strings"
  end
  if spec.margin_from ~= nil and type(spec.margin_from) ~= "string" then
    return false, "Invalid story partner"
  end
  if
    spec.handoff_suffix ~= nil
    and (type(spec.handoff_suffix) ~= "string" or not spec.handoff_suffix:match("^_[%w_]+$"))
  then
    return false, "Invalid handoff suffix"
  end
  cast[spec.name] = vim.deepcopy(spec)
  return true
end

function M.has(hero)
  return cast[hero] ~= nil
end

function M.writing(hero, key)
  local spec = cast[hero]
  return spec and spec.writing and spec.writing[key]
end

function M.scene(hero, key)
  local spec = cast[hero]
  return spec and spec.scenes and spec.scenes[key]
end

function M.chapters(hero)
  return cast[hero] and cast[hero].chapters == true
end

function M.margin_from(hero)
  return cast[hero] and cast[hero].margin_from
end

function M.handoff_suffix(hero)
  return cast[hero] and cast[hero].handoff_suffix or ""
end

local writing = require("yggdrasil.franchise.lore.elizabeth.companion")
local scenes = require("yggdrasil.franchise.lore.elizabeth.scenes")
for _, spec in ipairs({
  { name = "Scarlet Witch", chapters = true },
  { name = "Shadowheart", chapters = true, margin_from = "Aelith" },
  { name = "Aelith", chapters = true, margin_from = "Shadowheart" },
  { name = "Magik", chapters = true, handoff_suffix = "_limbo" },
}) do
  spec.writing = writing[spec.name]
  spec.scenes = scenes[spec.name]
  assert(M.register(spec))
end

return M
