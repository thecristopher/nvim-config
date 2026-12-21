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

return M
