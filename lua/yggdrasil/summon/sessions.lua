-- The Claudes running in this editor, each with its own state, and which one the panel shows. A Claude
-- whose terminal stands still or closes is done whatever its last hook said: Esc sends none, and an
-- organization can turn hooks off.
local actions = require("yggdrasil.summon.actions")
local registry = require("yggdrasil.summon.actions.sessions")

local M = {}

local PULSE_MS = 500

---@type table<string, SummonSession>
local sessions = {}
-- the session the panel shows, nil before its first event
local panel = nil
local timer = nil

--- The state of the panel's Claude.
---@return table
function M.panel_state()
  local session = panel and sessions[panel]
  return session and session.state or actions.initial()
end

--- Whether a session is the one the panel shows.
---@param id string
---@return boolean
function M.on_panel(id)
  return id == panel
end

--- The Claude that waits for an answer, nil when none does.
---@param watching fun(place: string|nil): boolean whether you already look at the one in a place
---@return SummonSession|nil
function M.waiting(watching)
  return registry.waiting(sessions, watching)
end

-- the terminal a Claude runs in, nil for one this editor did not place
local function terminal_of(place)
  if place == registry.PANEL then
    return require("yggdrasil.claude_panel").buffer()
  end
  local tab = registry.tab_of(place)
  return tab and require("yggdrasil.claude_panel.tab").buffer(tab) or nil
end

local function take_panel(id, event)
  local old = panel and sessions[panel] or nil
  if id == panel or not registry.takes_panel(old, event) then
    return
  end
  if panel and old and (event.source == "clear" or not registry.at_work(old)) then
    sessions[panel] = nil
  end
  panel = id
end

local function fold(session, event)
  local before = session.state
  session.state = actions.reduce(before, event, vim.uv.now())
  if event.hook == "UserPromptSubmit" then
    session.state.turn.status_before = vim.deepcopy(before.status)
  end
  if event.hook == "PermissionRequest" then
    session.waiting_at = vim.uv.now()
  end
  if before.phase == "idle" then
    session.pulse = nil
  end
  session.ended = event.hook == "SessionEnd"
  return before
end

--- Folds an event into the session it comes from.
---@param event table from yggdrasil.claude_ui.actions.bridge
---@return string id
---@return SummonSession session
---@return table before its state before the event
function M.take(event)
  local id = registry.key(event)
  local session = sessions[id] or { state = actions.initial() }
  sessions[id] = session
  session.place = event.place or session.place
  session.buf = terminal_of(session.place) or session.buf
  take_panel(id, event)
  return id, session, fold(session, event)
end

--- Lets go of a session that ended. The panel's stays for what the HUD says about it, until another
--- one takes its place.
---@param id string
function M.release(id)
  if sessions[id] and sessions[id].ended and id ~= panel then
    sessions[id] = nil
  end
end

local function stop()
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

local function check(on_quiet)
  local watched = false
  for id, session in pairs(sessions) do
    if registry.at_work(session) and session.buf and vim.api.nvim_buf_is_valid(session.buf) then
      watched = true
      local tick, event = vim.api.nvim_buf_get_changedtick(session.buf), nil
      session.pulse, event =
        require("yggdrasil.quest.actions").pulse(session.pulse, tick, vim.uv.now())
      if event == "quiet" then
        on_quiet(id, session, fold(session, { hook = "Quiet" }))
      end
    end
  end
  if not watched then
    stop()
  end
end

local function anyone_at_work()
  for _, session in pairs(sessions) do
    if session.buf and registry.at_work(session) then
      return true
    end
  end
  return false
end

--- Watches the terminals of the Claudes at work, only while there is one.
---@param on_quiet fun(id: string, session: SummonSession, before: table) told when one stands still
function M.watch(on_quiet)
  if timer or not anyone_at_work() then
    return
  end
  timer = assert(vim.uv.new_timer())
  timer:start(
    PULSE_MS,
    PULSE_MS,
    vim.schedule_wrap(function()
      check(on_quiet)
    end)
  )
  timer:unref()
end

--- The goodbyes of the Claudes that ran in a terminal, for one killed before its hooks could tell.
---@param buf integer
---@return table[] events
function M.goodbyes(buf)
  local events = {}
  for id, session in pairs(sessions) do
    if session.buf == buf and not session.ended then
      local name = id ~= registry.UNNAMED and id or nil
      table.insert(events, { hook = "SessionEnd", session = name, place = session.place })
    end
  end
  return events
end

return M
