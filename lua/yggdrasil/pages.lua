-- The palettes the landing page (docs/index.html) dresses itself in, one region a day, written to
-- docs/palettes.json by scripts/pages.sh. Only the franchises everyone plays go public, an opt in
-- one stays on the machine that opted in. Pure logic only.
local M = {}

-- the slots the page reads, in the order every entry writes them
M.SLOTS = { "base", "mantle", "crust", "surface0", "text", "subtext0", "yellow", "peach" }

--- One entry per open region of every franchise that plays without an opt in.
---@param lores table[] franchise lores, each { name, title, opt_in?, regions }
---@return table[] { franchise, region, character?, colors }
function M.palettes(lores)
  local entries = {}
  for _, lore in ipairs(lores) do
    if not lore.opt_in then
      for _, region in ipairs(require("yggdrasil.franchise.universe").open_regions(lore)) do
        local colors = {}
        for _, slot in ipairs(M.SLOTS) do
          colors[slot] = region.palette[slot]
        end
        table.insert(entries, {
          franchise = (require("yggdrasil.franchise.universe").resolve(lore, region) or {}).title
            or lore.title,
          region = region.title,
          character = region.character,
          colors = colors,
        })
      end
    end
  end
  return entries
end

local function quoted(text)
  return vim.json.encode(text or "")
end

--- The entries as JSON with a fixed key order, one region per line, so the file diffs cleanly.
---@param entries table[] from M.palettes
---@return string
function M.encode(entries)
  local lines = {}
  for _, entry in ipairs(entries) do
    local colors = {}
    for _, slot in ipairs(M.SLOTS) do
      table.insert(colors, ("%s: %s"):format(quoted(slot), quoted(entry.colors[slot])))
    end
    table.insert(
      lines,
      ('  { "franchise": %s, "region": %s, "character": %s, "colors": { %s } }'):format(
        quoted(entry.franchise),
        quoted(entry.region),
        quoted(entry.character),
        table.concat(colors, ", ")
      )
    )
  end
  return "[\n" .. table.concat(lines, ",\n") .. "\n]\n"
end

--- Every franchise's lore, read fresh.
---@return table[]
function M.lores()
  local actions = require("yggdrasil.franchise.actions")
  return vim.tbl_map(actions.lore, actions.all_names())
end

return M
