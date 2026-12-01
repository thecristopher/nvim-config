-- Claude Code in its panel, dressed by the franchise and aware of what Claude does. Claude's hooks
-- (core/claude_ui/bridge) send every event here over $NVIM: receive folds it into the state
-- (actions.reduce) and hands it to the pieces, each loaded the first time it is needed:
--   crown  the panel's winbar: phase, context left, helpers, tasks, model and cost
--   aura   the color of the panel's border and crown for what Claude is doing
--   trail  the lines Claude's edits landed on, glowing, and the picker to walk them
--   quest  Claude's task list as a boss fight
--   loot   the card a long turn ends on
--   ritual how the panel opens (the menu, the slide, the sprite) and leaves
--   forge  a float to write a long prompt in
-- `User EldentreeClaude` fires after every event with { event, state } for anyone else.
-- vim.g.eldentree_summon = false leaves the panel plain.
local actions = require("core.summon.actions")

local M = {}

local state = actions.initial()

local function enabled()
  return vim.g.eldentree_summon ~= false
end

--- What Claude is doing right now, as the last event left it.
---@return table
function M.state()
  return state
end

local function voice(moment)
  pcall(function()
    require("core.voice").say(moment)
  end)
end

-- the moments the character speaks up at, when the region has a clip for them
local function speak_for(before, after, event)
  if event.hook == "PermissionRequest" then
    voice("claude_waiting")
  elseif event.hook == "PreCompact" then
    voice("claude_compacted")
  elseif after.phase == "idle" and before.phase ~= "idle" and after.last_turn then
    if actions.worth_a_card(after.last_turn, require("core.summon.actions.loot").LONG_TURN_MS) then
      voice("claude_wrapped")
    end
  end
end

local function dispatch(before, event)
  require("core.summon.trail").on_event(event, state)
  require("core.summon.quest").on_event(event, before, state)
  require("core.summon.aura").update(before, state)
  require("core.summon.crown").refresh()
  if event.hook == "PermissionRequest" then
    require("core.summon.alert").waiting(event)
  end
  if event.hook == "PreCompact" then
    require("core.summon.crown").compact()
  end
  if event.hook == "Stop" or event.hook == "StopFailure" then
    require("core.summon.loot").on_stop(state, before)
  end
  speak_for(before, state, event)
end

--- Takes one event from Claude's hooks. Called over RPC, so it only queues the work and returns.
---@param event table from core.claude_ui.actions.bridge
function M.receive(event)
  if type(event) ~= "table" or not enabled() then
    return
  end
  vim.schedule(function()
    local before = state
    state = actions.reduce(state, event, vim.uv.now())
    if event.hook == "UserPromptSubmit" then
      state.turn.status_before = vim.deepcopy(before.status)
    end
    local ok, err = pcall(dispatch, before, event)
    if not ok then
      vim.notify_once("core/summon: " .. tostring(err), vim.log.levels.DEBUG)
    end
    vim.api.nvim_exec_autocmds("User", {
      pattern = "EldentreeClaude",
      modeline = false,
      data = { event = event, state = state },
    })
  end)
end

--- Opens Claude's panel the franchise's way, offering a menu when Claude is not running yet, or
--- sends it off again.
function M.toggle()
  require("core.summon.ritual").toggle()
end

-- the panel's border and crown keep the plain colors until Claude does something
local function default_highlights()
  vim.api.nvim_set_hl(0, "EldenSummonAura", { link = "WinSeparator", default = true })
  vim.api.nvim_set_hl(0, "EldenCrown", { link = "WinBar", default = true })
end

function M.setup()
  default_highlights()
  local group = vim.api.nvim_create_augroup("eldentree_summon", { clear = true })
  -- the crown goes on whenever the panel shows up, and the pieces repaint with the world
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinEnter", "TermOpen" }, {
    group = group,
    callback = function()
      if enabled() and package.loaded["claudecode"] then
        require("core.summon.crown").attach()
      end
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      default_highlights()
      if package.loaded["core.summon.crown"] then
        require("core.summon.crown").define_highlights()
        require("core.summon.aura").update(state, state)
      end
    end,
  })
  vim.api.nvim_create_user_command("Summon", M.toggle, {
    desc = "Open Claude's panel the franchise's way, or send it off",
  })
  vim.api.nvim_create_user_command("Trail", function()
    require("core.summon.trail").pick()
  end, { desc = "Walk the lines Claude changed this turn" })
  vim.api.nvim_create_user_command("Forge", function(args)
    local range = args.range > 0 and { args.line1, args.line2 } or nil
    require("core.summon.forge").open(range)
  end, { desc = "Write a long prompt for Claude in a float", range = true })
end

return M
