-- What the journey of the week needs from the rest of Yggdrasil: the worlds you can choose, the week
-- it already played and the look of its tree.
local themes = require("yggdrasil.themes")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_journey"

--- The open worlds with a place on the tree.
---@return OpeningWorld[]
function M.worlds()
  local lore = require("yggdrasil.franchise").current()
  local worlds = {}
  for _, region in ipairs(require("yggdrasil.themes.actions").regions()) do
    local stop = require("yggdrasil.franchise.universe").stop(lore, region)
    if stop then
      worlds[#worlds + 1] = {
        region = region.name,
        title = region.title,
        order = stop.order,
        color = region.palette.yellow,
      }
    end
  end
  return worlds
end

local function this_week()
  return require("yggdrasil.franchise").week()
end

--- Whether this week still has to choose its world. A pinned region leaves nothing to choose.
---@return boolean
function M.due()
  if themes.pinned or #M.worlds() < 2 then
    return false
  end
  local ok, lines = pcall(vim.fn.readfile, state_file, "", 1)
  return not (ok and lines[1] == this_week())
end

--- Keeps that the journey played, so it waits for the next Monday.
function M.remember()
  require("yggdrasil.utils").write_state(state_file, { this_week() })
end

--- How to plant the tree of a journey: the World Tree whatever the region's own scene is, each world
--- in its own color.
---@param worlds OpeningWorld[]
---@param here integer the world the thread climbs to
---@return table place for plant in yggdrasil/opening/tree
function M.place(worlds, here)
  local tints = {}
  for _, world in ipairs(worlds) do
    tints[world.order] = world.color
  end
  return { scene = "tree", name = "YGGDRASIL", here = here, tints = tints }
end

return M
