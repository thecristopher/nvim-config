--- Builds a portable inventory from the same expression and outfit declarations as Studio.
local M = {}
local profiles = require("yggdrasil.voice.motion.profiles")

local function timeline(face, motion)
  local holds = {}
  local elapsed = 0
  while true do
    local pose, playing = profiles.pose(elapsed, face, motion)
    if not playing then
      return holds
    end
    local last = holds[#holds]
    if last and last.pose == pose then
      last.ms = last.ms + profiles.beat
    else
      table.insert(holds, { pose = pose, ms = profiles.beat })
    end
    elapsed = elapsed + profiles.beat
  end
end

local function references(region)
  local files = {}
  if not region then
    return files
  end
  local function add(look)
    if look.portrait then
      table.insert(files, "images/portraits/" .. look.portrait)
    end
    if look.figure then
      table.insert(files, "images/portraits/" .. look.figure)
    end
  end
  add(region)
  for _, look in ipairs(region.looks or {}) do
    add(look)
  end
  return files
end

local function artwork(role)
  local files = {}
  for _, outfit in ipairs(role.outfits) do
    local root = "images/companions/" .. outfit.folder .. "/"
    for _, face in ipairs(vim.fn.sort(vim.tbl_keys(outfit.faces))) do
      local item = outfit.faces[face]
      if item.count > 0 then
        table.insert(files, root .. face .. ".png")
      end
      if item.count > 1 then
        for _, pose in ipairs(profiles.poses) do
          if pose ~= "neutral" and not vim.tbl_contains(item.missing, pose) then
            table.insert(files, root .. "motion/" .. face .. "/" .. pose .. ".png")
          end
        end
      end
    end
  end
  return files
end

--- Collects only the role's declared references, valid poses and effective timing.
---@param spec table
---@param role table
---@param region? table
---@return table
function M.manifest(spec, role, region)
  local timing = {}
  for _, face in ipairs(spec.faces) do
    timing[face] = timeline(face, spec.motion)
  end
  return {
    version = 1,
    id = spec.id,
    name = spec.name,
    region = region and region.name,
    universe = region and region.universe,
    references = references(region),
    artwork = artwork(role),
    outfits = role.outfits,
    poses = profiles.poses,
    timing = timing,
  }
end

return M
