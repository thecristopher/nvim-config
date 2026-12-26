-- Which Claude an event comes from. Several run in one editor, the panel's and one per ticket tab,
-- and each keeps its own state. Every Claude is started with its place in the environment
-- (YGGDRASIL_CLAUDE_PLACE), which its hooks report back. Pure logic only, yggdrasil/summon keeps them.
local M = {}

M.PANEL = "panel"
-- the key of a Claude too old to say its session
M.UNNAMED = "current"

---@class SummonSession
---@field state table from yggdrasil.summon.actions
---@field place? string "panel" or "tab:<id>", nil for a Claude in any other terminal
---@field buf? integer the terminal it runs in
---@field waiting_at? integer when it last asked for something
---@field pulse? table how its terminal moves, from yggdrasil.quest.actions
---@field ended? boolean

--- The place of a Claude with a tab of its own.
---@param id string
---@return string
function M.tab_place(id)
  return "tab:" .. id
end

--- The tab a place names, nil when it is not a tab.
---@param place string|nil
---@return string|nil
function M.tab_of(place)
  return place and place:match("^tab:(.+)$") or nil
end

--- The name a session's state is kept under.
---@param event table
---@return string
function M.key(event)
  return event.session or M.UNNAMED
end

--- Whether an event's session becomes the one the panel shows. A Claude another Claude runs from its
--- shell inherits the panel's place, so while the panel's own is at work it keeps the panel.
---@param current SummonSession|nil the session the panel shows now
---@param event table from another session
---@return boolean
function M.takes_panel(current, event)
  if event.place and event.place ~= M.PANEL then
    return false
  end
  if not current then
    return true
  end
  if event.place ~= current.place then
    return event.place == M.PANEL
  end
  -- only a Claude on screen has a statusline, and a cleared or resumed one starts on purpose
  return event.hook == "Status"
    or event.source == "clear"
    or event.source == "resume"
    or current.state.phase == "idle"
end

--- The Claude that waits for an answer, the last one to ask first, leaving the one you already look
--- at for the end.
---@param sessions table<string, SummonSession>
---@param watching fun(place: string|nil): boolean
---@return SummonSession|nil
function M.waiting(sessions, watching)
  local found, found_watched
  for _, session in pairs(sessions) do
    if session.state.phase == "waiting" then
      local watched = watching(session.place)
      local newer = found and (session.waiting_at or 0) > (found.waiting_at or 0)
      if not found or (found_watched and not watched) or (found_watched == watched and newer) then
        found, found_watched = session, watched
      end
    end
  end
  return found
end

--- Whether a session is at work, so its terminal should be moving. One that waits stands still too.
---@param session SummonSession
---@return boolean
function M.at_work(session)
  return session.state.phase ~= "idle" and session.state.phase ~= "waiting"
end

return M
