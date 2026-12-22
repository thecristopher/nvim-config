-- The HUD's Today tab: one place for what the day holds, gathered from every module that offers a
-- `hub_item`. Pure gathering only, the modules decide what their item says.
local M = {}

-- the modules asked for a Today item, in the order they show: the logins first, then what waits
-- on you, then how the week goes, then what keeps you company
M.SOURCES = {
  "yggdrasil.logins",
  "yggdrasil.reviews",
  "yggdrasil.jira",
  "yggdrasil.ci",
  "yggdrasil.standup",
  "yggdrasil.approval",
  "yggdrasil.ladder",
  "yggdrasil.expedition",
  "yggdrasil.summon",
  "yggdrasil.workbench.spirits",
  "yggdrasil.agents",
  "yggdrasil.voice.studio",
  "yggdrasil.music",
}

--- Asks each source for its Today item, skipping the ones that are missing, have nothing to say
--- or fail, so one broken module never empties the tab.
---@param sources string[] module names
---@param load fun(name: string): table|nil returns the module, nil when it is not around
---@return table[] # the items, in the order of sources
function M.gather(sources, load)
  local items = {}
  for _, name in ipairs(sources) do
    local source = load(name)
    local hub_item = type(source) == "table" and source.hub_item or nil
    local ok, item = false, nil
    if type(hub_item) == "function" then
      ok, item = pcall(hub_item)
    end
    if ok and type(item) == "table" and item.name then
      item.source = name
      table.insert(items, item)
    end
  end
  return items
end

-- what keeps you company while you work, never a next step. The bond has its own row beside them and
-- the player under the lists already shows the song
M.COMPANY = {
  ["yggdrasil.ladder"] = true,
  ["yggdrasil.expedition"] = true,
  ["yggdrasil.voice.studio"] = true,
}
M.ELSEWHERE = { ["yggdrasil.approval"] = true, ["yggdrasil.music"] = true }

--- Splits Today for a HUD with a tab for memories: the work stays, the company moves there.
---@param items table[]
---@return table[] work
---@return table[] company
function M.split(items)
  local work, company = {}, {}
  for _, item in ipairs(items) do
    if M.COMPANY[item.source] then
      table.insert(company, item)
    elseif not M.ELSEWHERE[item.source] then
      table.insert(work, item)
    end
  end
  return work, company
end

--- Where an item went after its tab was gathered again, so an answer landing in the background never
--- slides another item under the cursor.
---@param items table[]
---@param id string|nil
---@param index integer where the cursor was
---@return integer
function M.place_of(items, id, index)
  for i, item in ipairs(items) do
    if id and item.id == id then
      return i
    end
  end
  return index
end

return M
