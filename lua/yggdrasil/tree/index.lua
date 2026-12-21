-- Only paths with work left contribute to a directory. Update ancestors on
-- transitions (zero to one or vice versa), not on every diagnostic redraw.
local M = {}
local function change(counts, path, delta)
  local parent = ""
  for folder in path:gmatch("([^/]+)/") do
    parent = parent == "" and folder or (parent .. "/" .. folder)
    local n = (counts[parent] or 0) + delta
    counts[parent] = n > 0 and n or nil
  end
end

function M.set(index, relative, present)
  if not relative or (index.files[relative] == true) == present then
    return false
  end
  index.files[relative] = present or nil
  change(index.dirs, relative, present and 1 or -1)
  return true
end
function M.new()
  return { files = {}, dirs = {} }
end
function M.width(columns, siblings)
  return math.min(44, math.max(20, math.floor(columns * (siblings > 1 and 0.19 or 0.245))))
end
return M
