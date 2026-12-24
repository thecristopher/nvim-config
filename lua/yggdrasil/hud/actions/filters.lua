-- Atlas keeps its original list so filtering never asks a source to refresh.
local M = {}

local groups = { "Reviews", "PR / CI", "Mentions", "To do", "Work", "Decisions" }

local styles = {
  Reviews = { "󰈈", "YggHudReview", "Rev" },
  ["PR / CI"] = { "󰓂", "YggHudPull", "PR" },
  Mentions = { "@", "YggHudMention", "Msg" },
  ["To do"] = { "󰄱", "YggHudTodo", "Todo" },
  Work = { "◆", "YggHudWork", "Work" },
  Decisions = { "󰄬", "YggHudDecision", "Dec" },
}

local descriptions = {
  Reviews = "Pull requests waiting for your review",
  ["PR / CI"] = "Failed runs, requested changes and approved pull requests",
  Mentions = "Questions and requests that need your reply",
  ["To do"] = "Assigned tickets to analyze or resume",
  Work = "Work in progress and open quests",
  Decisions = "Desk analyses and changes waiting for approval",
}

--- Move across the categories in display order, starting at either end from All.
---@param group? string
---@param step integer
---@return string
function M.cycle(group, step)
  for i, name in ipairs(groups) do
    if group == name then
      return groups[(i - 1 + step) % #groups + 1]
    end
  end
  return step > 0 and groups[1] or groups[#groups]
end

local function choices(items, missing)
  local totals = {}
  for _, item in ipairs(items) do
    if styles[item.badge] then
      item.badge_hl = styles[item.badge][2]
    end
    for group in pairs(item.reasons or {}) do
      totals[group] = (totals[group] or 0) + 1
    end
  end
  local rows = {}
  for _, group in ipairs(groups) do
    local style = styles[group]
    local count = totals[group] or 0
    local badge = tostring(count)
    if missing and missing[group] then
      badge = count > 0 and (badge .. "+") or "?"
    end
    table.insert(rows, {
      icon = style[1],
      icon_hl = style[2],
      badge_hl = style[2],
      short = style[3],
      id = "filter:" .. group,
      filter = group,
      name = group,
      count = count,
      badge = badge,
      desc = descriptions[group],
    })
  end
  return rows
end

local function matches(items, group, missing)
  local rows = {}
  for _, item in ipairs(items) do
    local reason = item.reasons and item.reasons[group]
    if reason then
      local copy = vim.tbl_extend("force", item, { badge = group })
      copy.icon, copy.icon_hl = styles[group][1], styles[group][2]
      copy.badge_hl = copy.icon_hl
      copy.next_step = item.hint_for and item.hint_for(group) or item.next_step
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
      name = missing and "Source unavailable" or "No matches",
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
  tab.categories = choices(tab.original, tab.missing)
  tab.active_filter = group
  if picking then
    tab.heading = "Filters  0 All"
    tab.items = tab.categories
  elseif group then
    tab.heading = "F " .. group .. "  0 All"
    tab.items = matches(tab.original, group, tab.missing and tab.missing[group])
  else
    tab.heading = "All  ·  F Filters  ·  / Find a ticket"
    tab.items = tab.original
  end
end

return M
