-- Atlas keeps its original list so filtering never asks a source to refresh.
local M = {}

local groups = { "Reviews", "PR / CI", "Mentions", "To do", "Work", "Decisions" }

local function choices(items)
  local totals = {}
  for _, item in ipairs(items) do
    for group in pairs(item.reasons or {}) do
      totals[group] = (totals[group] or 0) + 1
    end
  end
  local rows = {}
  for _, group in ipairs(groups) do
    table.insert(rows, {
      id = "filter:" .. group,
      filter = group,
      name = group,
      count = totals[group] or 0,
      badge = tostring(totals[group] or 0),
      desc = "Enter filters Today by " .. group .. ".  0 shows everything.",
    })
  end
  return rows
end

local function matches(items, group)
  local rows = {}
  for _, item in ipairs(items) do
    local reason = item.reasons and item.reasons[group]
    if reason then
      local copy = vim.tbl_extend("force", item, { badge = group })
      copy.name = item.subject .. "  " .. reason
      if item.filtered then
        copy.use = function()
          item.filtered(group)
        end
      end
      table.insert(rows, copy)
    elseif item.id == "queue:state" then
      table.insert(rows, item)
    end
  end
  if #rows == 0 then
    table.insert(rows, {
      name = "No matches",
      desc = "F opens filters.  0 shows everything.",
    })
  end
  return rows
end

--- Project the cached home tab into the filter list, a category or the original order.
---@param tab table
---@param group? string
---@param picking? boolean
function M.apply(tab, group, picking)
  tab.original = tab.original or tab.items
  if picking then
    tab.heading = "Filters  0 All"
    tab.items = choices(tab.original)
  elseif group then
    tab.heading = "F " .. group .. "  0 All"
    tab.items = matches(tab.original, group)
  else
    tab.heading = "F Filters"
    tab.items = tab.original
  end
end

return M
