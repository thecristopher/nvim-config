-- Claude Code in its panel, dressed by the franchise and aware of what Claude does. Claude's hooks
-- (yggdrasil/claude_ui/bridge) send every event here over $NVIM: receive folds it into the state
-- (actions.reduce) and hands it to the pieces, each loaded the first time it is needed:
--   crown  the panel's winbar: phase, context left, helpers, tasks, model and cost
--   aura   the color of the panel's border and crown for what Claude is doing
--   trail  the lines Claude's edits landed on, glowing, and the picker to walk them
--   quest  Claude's task list as a boss fight
--   loot   the card a long turn ends on
--   ritual how the panel opens (the menu, the slide, the sprite) and leaves
--   forge  a float to write a long prompt in
-- Several Claudes can run in one editor, so each session keeps its own state (sessions.lua): the
-- crown and the aura read the panel's, everything else follows the session an event comes from.
-- `User YggdrasilClaude` fires after every event with { event, state } for anyone else.
-- vim.g.yggdrasil_summon = false leaves the panel plain.
local day = require("yggdrasil.summon.actions.day")
local sessions = require("yggdrasil.summon.sessions")

local M = {}

local function enabled()
  return vim.g.yggdrasil_summon ~= false
end

--- What the panel's Claude is doing right now, as its last event left it.
---@return table
function M.state()
  return sessions.panel_state()
end

--- The Claude that waits for your answer, nil when none does.
---@return SummonSession|nil
function M.waiting()
  return sessions.waiting(require("yggdrasil.summon.alert").watching)
end

local function voice(moment, vars)
  pcall(function()
    require("yggdrasil.voice").say(moment, vars)
  end)
end

-- when the character last spoke about Claude's work, the calm before the next small thing runs from it
local spoke_at = nil

-- the character speaks as the one doing Claude's work, at the moments that change something. One
-- that falls inside the calm still counts toward her arc and your health, it just goes unsaid
local function speak_for(before, after, event)
  local moments = require("yggdrasil.summon.actions.moments")
  local found =
    moments.detect(before, after, event, require("yggdrasil.summon.actions.loot").LONG_TURN_MS)
  if not found then
    return
  end
  local now = vim.uv.now()
  if not moments.speaks(found.moment, spoke_at, now) then
    return pcall(function()
      require("yggdrasil.voice").witness(found.moment)
    end)
  end
  spoke_at = now
  voice(found.moment, found.vars)
end

local DAY_FILE = vim.fn.stdpath("state") .. "/yggdrasil_claude_day.json"

-- the cost the statusline reported last per session and what it was when the day started, kept on
-- disk when a turn ends and on exit
local seen_costs = {}
local costs_unsaved = false

---@return string
local function today()
  return tostring(os.date("%Y-%m-%d"))
end

local function read_day()
  return require("yggdrasil.utils").read_json_state(DAY_FILE)
end

local function write_day(next_day)
  require("yggdrasil.utils").write_state(DAY_FILE, { vim.json.encode(next_day) })
end

-- every session's latest cost folded into the stored day
local function with_costs(stored)
  local next_day = stored
  for session, seen in pairs(seen_costs) do
    seen = day.see_cost(seen, today())
    seen_costs[session] = seen
    next_day = day.add_cost(next_day, today(), session, seen.cost, seen.base)
  end
  costs_unsaved = false
  return next_day
end

local function note_cost(event)
  if not event.session or type(event.cost) ~= "number" then
    return
  end
  local seen = seen_costs[event.session]
  seen_costs[event.session] = day.see_cost(seen, today(), event.cost)
  costs_unsaved = costs_unsaved or not seen or seen.cost ~= event.cost
end

-- a turn that ended counts toward Claude's day, with what it changed and what it has cost
local function record_turn(state)
  local ended = state.last_turn
  if not ended then
    return
  end
  local next_day = day.add_turn(read_day(), today(), {
    at = os.time(),
    failed = ended.failed == true,
    files = #(ended.files or {}),
  })
  write_day(with_costs(next_day))
end

-- what only the panel wears, so a Claude in a tab never repaints it
local function dress_panel(before, state, event)
  require("yggdrasil.summon.aura").update(before, state)
  require("yggdrasil.summon.crown").refresh()
  if event.hook == "PreCompact" then
    require("yggdrasil.summon.crown").compact()
  end
end

local function dispatch(id, session, before, event)
  local state = session.state
  require("yggdrasil.progress.agent").receive(event, state)
  require("yggdrasil.summon.trail").on_event(event, state)
  require("yggdrasil.summon.quest").on_event(event, before, state)
  if sessions.on_panel(id) then
    dress_panel(before, state, event)
  end
  if event.hook == "PermissionRequest" then
    require("yggdrasil.summon.alert").waiting(event)
  end
  if event.hook == "Status" then
    note_cost(event)
  end
  if event.hook == "Stop" or event.hook == "StopFailure" then
    record_turn(state)
    require("yggdrasil.summon.loot").on_stop(state, before, function()
      return session.state
    end)
  end
  speak_for(before, state, event)
end

-- its terminal stands still, so it is done even without a hook saying so
local function settled(id, session, before)
  if sessions.on_panel(id) then
    dress_panel(before, session.state, { hook = "Quiet" })
  end
end

local function handle(event)
  local id, session, before = sessions.take(event)
  local ok, err = pcall(dispatch, id, session, before, event)
  if not ok then
    vim.notify_once("yggdrasil/summon: " .. tostring(err), vim.log.levels.DEBUG)
  end
  sessions.watch(settled)
  vim.api.nvim_exec_autocmds("User", {
    pattern = "YggdrasilClaude",
    modeline = false,
    data = { event = event, state = session.state },
  })
  sessions.release(id)
end

--- Takes one event from Claude's hooks. Called over RPC, so it only queues the work and returns.
---@param event table from yggdrasil.claude_ui.actions.bridge
function M.receive(event)
  if type(event) ~= "table" or not enabled() then
    return
  end
  vim.schedule(function()
    handle(event)
  end)
end

--- Has the week's character tell what Claude finished since a moment, if anything did: the
--- editor calls it when it wakes from a rest.
---@param since integer epoch seconds, when the rest began
function M.recap_since(since)
  if not enabled() then
    return
  end
  local said = day.recap(day.away(read_day(), since))
  if said then
    voice(said.moment, said.vars)
  end
end

-- what the HUD says about Claude's day, from the day already on disk
local function hub_desc(summary)
  local parts = { ("%d turns today"):format(summary.turns) }
  if summary.failed > 0 then
    table.insert(parts, ("%d failed"):format(summary.failed))
  end
  if summary.cost > 0 then
    table.insert(parts, day.dollars(summary.cost))
  end
  if summary.last_at then
    local ago = require("yggdrasil.hud.actions").ago(os.time() - summary.last_at)
    table.insert(parts, "last " .. ago)
  end
  return table.concat(parts, ", ") .. "."
end

--- One HUD item about Claude's day (turns, failures, cost and the last turn), nil before the
--- first turn of the day. Reads only the day already on disk.
---@return table|nil item { icon, name, slot, count?, desc, use, check }
function M.hub_item()
  local summary = day.today(read_day(), today())
  if not summary then
    return nil
  end
  local desc = hub_desc(summary)
  local live = M.state().status or {}
  return {
    icon = "󰚩",
    name = "Claude",
    slot = "Claude",
    count = summary.turns,
    desc = desc,
    use = M.toggle,
    check = function()
      local lines = { "Claude", "", "Turns     " .. summary.turns, "Failed    " .. summary.failed }
      table.insert(lines, "Cost      " .. day.dollars(summary.cost) .. " today")
      if type(live.cost) == "number" then
        table.insert(lines, "Session   " .. day.dollars(live.cost))
      end
      if type(live.context) == "number" then
        table.insert(lines, ("Context   %d%% used"):format(math.floor(live.context * 100 + 0.5)))
      end
      return vim.list_extend(lines, { "", desc })
    end,
  }
end

--- Opens Claude's panel the franchise's way, offering a menu when Claude is not running yet, or
--- sends it off again.
function M.toggle()
  require("yggdrasil.summon.ritual").toggle()
end

-- the panel's border and crown keep the plain colors until Claude does something
local function default_highlights()
  vim.api.nvim_set_hl(0, "YggSummonAura", { link = "WinSeparator", default = true })
  vim.api.nvim_set_hl(0, "YggCrown", { link = "WinBar", default = true })
end

function M.setup()
  default_highlights()
  local group = vim.api.nvim_create_augroup("yggdrasil_summon", { clear = true })
  -- the crown goes on whenever the panel shows up, and the pieces repaint with the world
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "TermOpen" }, {
    group = group,
    callback = function()
      if enabled() and package.loaded["claudecode"] then
        require("yggdrasil.summon.crown").attach()
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "TermClose", "BufWipeout" }, {
    group = group,
    callback = function(args)
      vim.tbl_map(M.receive, sessions.goodbyes(args.buf))
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      default_highlights()
      if package.loaded["yggdrasil.summon.crown"] then
        require("yggdrasil.summon.crown").define_highlights()
        require("yggdrasil.summon.aura").update(M.state(), M.state())
      end
    end,
  })
  -- the cost of a session's last turn is reported after it ended, so it is kept on the way out
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      if costs_unsaved then
        write_day(with_costs(read_day()))
      end
    end,
  })
  vim.api.nvim_create_user_command("Summon", M.toggle, {
    desc = "Open Claude's panel the franchise's way, or send it off",
  })
  vim.api.nvim_create_user_command("Trail", function()
    require("yggdrasil.summon.trail").pick()
  end, { desc = "Walk the lines Claude changed this turn" })
  vim.api.nvim_create_user_command("Forge", function(args)
    local range = args.range > 0 and { args.line1, args.line2 } or nil
    require("yggdrasil.summon.forge").open(range)
  end, { desc = "Write a long prompt for Claude in a float", range = true })
end

return M
