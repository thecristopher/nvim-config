-- Registered portraits and outfits. The renderer does not need to know the cast.
local M = {}
local cast = {}

M.faces = {
  "neutral",
  "happy",
  "smug",
  "angry",
  "thinking",
  "worried",
  "flustered",
  "sleepy",
  "proud",
  "affectionate",
  "laughing",
  "surprised",
}

local function identifier(value)
  return type(value) == "string" and value:match("^[%w_-]+$") ~= nil
end

local function folder(value)
  if type(value) ~= "string" or value == "" then
    return false
  end
  for _, part in ipairs(vim.split(value, "/", { plain = true })) do
    if not identifier(part) then
      return false
    end
  end
  return true
end

local function valid_motion(options)
  if options == nil then
    return true
  end
  if type(options) ~= "table" then
    return false
  end
  local known = { blink = true, breath = true, rest = true }
  for key, value in pairs(options) do
    if not known[key] or type(value) ~= "number" or not (value >= 0.5 and value <= 2) then
      return false
    end
  end
  return true
end

--- Adds a character's declarative portrait sheet to the registry.
---@param spec table
---@return boolean, string?
function M.register(spec)
  if
    type(spec) ~= "table"
    or not identifier(spec.id)
    or type(spec.name) ~= "string"
    or spec.name == ""
  then
    return false, "A companion needs an ID and name"
  end
  if not valid_motion(spec.motion) then
    return false, "Motion multipliers for blink, breath and rest must be between 0.5 and 2"
  end
  if cast[spec.name] then
    return false, "Companion already registered"
  end
  local faces = spec.faces or M.faces
  if type(faces) ~= "table" or not vim.islist(faces) or #faces == 0 then
    return false, "A companion needs expressions"
  end
  if spec.extra_faces then
    faces = vim.list_extend(vim.deepcopy(faces), spec.extra_faces)
  end
  for _, face in ipairs(faces) do
    if not identifier(face) then
      return false, "Invalid expression"
    end
  end
  if
    spec.outfit_state
    and (type(spec.outfit_state) ~= "string" or not spec.outfit_state:match("^[%w_-]+%.json$"))
  then
    return false, "Invalid outfit state filename"
  end
  if spec.outfits and (type(spec.outfits) ~= "table" or not spec.outfit_state) then
    return false, "Outfits need a state file"
  end
  for name, option in pairs(spec.outfits or {}) do
    if
      not identifier(name)
      or type(option) ~= "table"
      or not folder(option.folder)
      or type(option.unlocked) ~= "function"
    then
      return false, "Invalid outfit"
    end
  end
  cast[spec.name] = vim.deepcopy(spec)
  cast[spec.name].faces = vim.deepcopy(faces)
  return true
end

--- Returns a companion declaration without exposing the registry.
---@param name string
---@return table?
function M.get(name)
  return vim.deepcopy(cast[name])
end

--- Lists the registered names for the preview command.
---@return string[]
function M.names()
  return vim.fn.sort(vim.tbl_keys(cast))
end

--- Resolves names containing spaces before treating the final word as an expression.
---@param text string
---@param fallback? string
---@return string?, string
function M.parse(text, fallback)
  text = vim.trim(text)
  if text == "" then
    return fallback, "neutral"
  end
  if cast[text] then
    return text, "neutral"
  end
  local name, face = text:match("^(.-)%s+(%S+)$")
  return name or text, face or "neutral"
end

--- Completes full character names and their expression arguments.
---@param text string
---@return string[]
function M.complete(text)
  for name, spec in pairs(cast) do
    if vim.startswith(text, name .. " ") then
      return vim.deepcopy(spec.faces)
    end
  end
  return M.names()
end

--- Returns the portrait directory for an unlocked outfit or the default sheet.
---@param spec table
---@param outfit? string
---@return string
function M.directory(spec, outfit)
  local option = spec.outfits and spec.outfits[outfit]
  if option and option.unlocked() then
    return option.folder
  end
  return spec.id
end

for _, spec in ipairs(require("yggdrasil.franchise.lore.elizabeth.companions")) do
  assert(M.register(spec))
end

return M
