-- Wardrobe selections keep their existing state files and unlock predicates.
local M = {}
local characters = require("yggdrasil.voice.characters")

local function path(spec)
  return vim.fs.joinpath(vim.fn.stdpath("state"), spec.outfit_state)
end

--- Reads a saved selection without changing the character's affinity.
---@param spec table
---@return string
function M.current(spec)
  if not spec.outfit_state then
    return "classic"
  end
  local saved = require("yggdrasil.utils").read_json_state(path(spec))
  return saved and spec.outfits and spec.outfits[saved.name] and saved.name or "classic"
end

--- Equips an unlocked outfit and updates the visible companion.
---@param name string
---@param outfit string
function M.equip(name, outfit)
  local spec = characters.get(name)
  if not spec or not spec.outfit_state then
    return
  end
  local option = spec.outfits and spec.outfits[outfit]
  if outfit == "" then
    local parts = { name, M.current(spec) }
    for key, item in pairs(spec.outfits or {}) do
      parts[#parts + 1] = key
        .. (item.unlocked() and " unlocked" or " at " .. (item.requirement or "a later milestone"))
    end
    return vim.notify(table.concat(parts, " · "), vim.log.levels.INFO, { title = "Voice" })
  end
  if outfit ~= "classic" and not option then
    return vim.notify("Unknown outfit: " .. outfit, vim.log.levels.WARN, { title = "Voice" })
  end
  if option and not option.unlocked() then
    return vim.notify(
      name .. " unlocks " .. outfit .. " at " .. (option.requirement or "a later milestone"),
      vim.log.levels.INFO,
      { title = "Voice" }
    )
  end
  require("yggdrasil.state").update(path(spec), function()
    return { name = outfit }
  end, function(ok)
    if not ok then
      return vim.notify("Could not save outfit", vim.log.levels.WARN, { title = "Voice" })
    end
    local hud = package.loaded["yggdrasil.hud"]
    if hud then
      hud.refresh(true)
    end
    require("yggdrasil.voice.dialogue").write(name, name .. " · " .. outfit, "proud")
  end)
end

return M
