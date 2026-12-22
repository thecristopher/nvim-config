-- The worlds a franchise travels through. Each region belongs to one, and a world with an `order` takes
-- its turn by the week, so every Monday lands somewhere new. Its fields word the Atlas HUD and its
-- mechanics lay over the franchise's own.
local M = {}
local defaults = {
  home = "Home",
  projects = "Projects",
  quests = "Quests",
  memories = "Memories",
  symbol = "󰃭",
  victory = "Quest complete",
}

--- A region's world with every field the HUD reads.
---@param lore table
---@param region table
---@return table
function M.resolve(lore, region)
  local universe = (lore.universes or {})[region.universe]
  return vim.tbl_extend("force", defaults, universe or {}, region.atlas or {})
end

--- The world the region in use belongs to.
---@return table
function M.current()
  return M.resolve(require("yggdrasil.franchise").current(), require("yggdrasil.themes").current())
end

-- the week of the first step, so opening or sealing a world later never depends on the epoch
M.START = 2970

-- every world with a place on the tree, by its order
local function hung(lore)
  local worlds = {}
  for key, universe in pairs(lore.universes or {}) do
    if universe.order then
      worlds[#worlds + 1] = {
        key = key,
        order = universe.order,
        title = universe.title,
        sealed = universe.sealed,
        regions = {},
      }
    end
  end
  table.sort(worlds, function(a, b)
    return a.order < b.order
  end)
  return worlds
end

--- Whether a region can be visited: neither it nor its world is sealed.
---@param lore table
---@param region table
---@return boolean
function M.open(lore, region)
  local world = (lore.universes or {})[region.universe] or {}
  return not (region.sealed or world.sealed)
end

--- The regions of a lore anybody can visit today.
---@param lore table
---@return table[]
function M.open_regions(lore)
  return vim.tbl_filter(function(region)
    return M.open(lore, region)
  end, lore.regions or {})
end

--- The worlds that take turns by the week, in order, each with the open regions that live there.
---@param lore table
---@return { key: string, order: integer, title: string, regions: string[] }[] empty when the lore has no route
function M.route(lore)
  local by_key = {}
  local worlds = hung(lore)
  for _, world in ipairs(worlds) do
    by_key[world.key] = world
  end
  for _, region in ipairs(M.open_regions(lore)) do
    local world = by_key[region.universe]
    if world then
      table.insert(world.regions, region.name)
    end
  end
  return vim.tbl_filter(function(world)
    return not world.sealed and #world.regions > 0
  end, worlds)
end

--- The places on the tree whose world is still sealed.
---@param lore table
---@return table<integer, true>
function M.sealed(lore)
  local dark = {}
  for _, world in ipairs(hung(lore)) do
    dark[world.order] = world.sealed
  end
  return dark
end

--- The region a week travels to: the next world every week, and when several regions share a world
--- each lap of the route visits another one.
---@param lore table
---@param week integer weeks since the epoch
---@return string|nil region name, nil when the lore has no route
function M.of_the_week(lore, week)
  local worlds = M.route(lore)
  if #worlds == 0 then
    return nil
  end
  local walked = week - M.START
  local regions = worlds[walked % #worlds + 1].regions
  return regions[math.floor(walked / #worlds) % #regions + 1]
end

--- Where a region's world stands on the route, counting only the open ones, and the place it hangs on
--- the tree.
---@param lore table
---@param region table
---@return { at: integer, of: integer, order: integer, title: string }|nil nil off the route
function M.stop(lore, region)
  local worlds = M.route(lore)
  for at, world in ipairs(worlds) do
    if world.key == region.universe then
      return { at = at, of = #worlds, order = world.order, title = world.title }
    end
  end
  return nil
end

--- The foes of every open world, for the bestiary.
---@param universes table<string, table>
---@return string[] in the order of the tree
function M.enemies(universes)
  local names = {}
  for _, world in ipairs(hung({ universes = universes })) do
    if not world.sealed then
      vim.list_extend(names, universes[world.key].enemies or {})
    end
  end
  return names
end

return M
