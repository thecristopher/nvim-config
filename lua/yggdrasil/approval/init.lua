-- The week's character keeps count of how you work: green tests, CI, pushes and PRs win her over,
-- failures cost you. Her approval picks the stage of her arc her lines come from, and crossing a
-- line plays its scene once, and so do Friday's last call and Monday's memory of last week. Only a
-- region whose script has an `arc` keeps count.
-- `:Approval` shows where you stand, `<leader>jq` opens the question she left open.
local actions = require("yggdrasil.approval.actions")

local bonds = require("yggdrasil.approval.bonds")
local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_approval.json"
-- nf-fa-heart, the counter's mark
local HEART = "\u{f004}"

-- the role key and arc of a region, nil when its character has no arc
---@return { key: string, arc: ApprovalArc }|nil
local function arc_of(region)
  local franchise = require("yggdrasil.franchise")
  local script = (franchise.current().script or {})[region.name]
  if not (script and script.arc) then
    return nil
  end
  return { key = franchise.name() .. "/" .. region.name, arc = script.arc }
end

local function load(role)
  local saved = require("yggdrasil.utils").read_json_state(state_file)
  return bonds.read(saved, require("yggdrasil.franchise").week(), role)
end

local function active(role, week)
  local current = arc_of(require("yggdrasil.themes").current())
  return current and current.key == role.key and require("yggdrasil.franchise").week() == week
end

local function update(role, change, after)
  local week = require("yggdrasil.franchise").week()
  local finished = false
  require("yggdrasil.state").update(state_file, function(saved)
    return bonds.update(saved, week, role, change)
  end, function(ok, result)
    finished = true
    if not ok then
      vim.notify("Could not save approval", vim.log.levels.WARN, { title = "Approval" })
    elseif after and result and active(role, week) then
      after(result, week)
    end
  end)
  if not finished and not after and #vim.api.nvim_list_uis() == 0 then
    vim.wait(700, function()
      return finished
    end, 10)
  end
end

-- how long the notice waits for her line to be over before it shows anyway: a line that lost
-- its turn in the voice's queue never ends
local ANSWER_WAIT_MS = 90000

local scene_opts

-- what her stage still asks this week, with its answers, or whether one scene does
local function pending(region, role, state, only)
  local lore = require("yggdrasil.franchise").current()
  return actions.pending(state, role.arc, lore.choices, region.name, only)
end

local function announce_stage()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilApprovalStage", modeline = false })
end

-- her reply to the answer picked, out loud, then the scene the answer took her to, if any
local function answer(role, scene, choice, index)
  update(role, function(state)
    if not actions.can_choose(state, scene) then
      return
    end
    local next_state, reached =
      actions.settle(actions.choose(state, scene, choice, index), role.arc)
    return next_state, { reached = reached, gained = next_state.points - state.points }
  end, function(result, week)
    local reached = result.reached
    require("yggdrasil.approval.heart").pop(result.gained)
    require("yggdrasil.utils").refresh_statusline()
    require("yggdrasil.voice").say("answered", nil, {
      line = choice.reply,
      next = reached and { moment = reached, opts = scene_opts(reached, role, week) } or nil,
    })
    if reached then
      announce_stage()
    end
  end)
end

-- what she said out loud in the scenes of this session, so her question opened later still carries it
---@type table<string, string>
local spoken = {}

local function spoken_id(role, week, scene)
  return table.concat({ role.key, week, scene }, " ")
end

-- opens the question still waiting, with what she said over the answers. Putting it off keeps it open
local function open_question(role)
  local region = require("yggdrasil.themes").current()
  local week = require("yggdrasil.franchise").week()
  local scene, choices = pending(region, role, (load(role)))
  if not (scene and choices) then
    return false
  end
  require("yggdrasil.approval.question").open({
    character = region.character,
    line = spoken[spoken_id(role, week, scene)] or require("yggdrasil.voice").line(scene),
    choices = choices,
    on_answer = function(choice, index)
      answer(role, scene, choice, index)
    end,
  })
  return true
end

-- says she waits, once her line is over. The heart keeps saying it until you answer
local function announce_question(role, week, scene, said)
  local region = require("yggdrasil.themes").current()
  if not pending(region, role, (load(role)), scene) then
    return
  end
  spoken[spoken_id(role, week, scene)] = said
  require("yggdrasil.approval.question").announce(region.character)
  require("yggdrasil.utils").refresh_statusline()
end

-- voices every reply while she speaks, so the one you earn plays at once
local function prepare_replies(role, scene)
  local region = require("yggdrasil.themes").current()
  local _, choices = pending(region, role, (load(role)), scene)
  if choices then
    local replies = vim.tbl_map(function(choice)
      return choice.reply
    end, choices)
    require("yggdrasil.voice.studio").prepare(region, replies)
  end
end

-- how a scene is said: once her line is over a notice says she waits, if it asks something
function scene_opts(scene, role, week)
  local asked = false
  local function ask(line)
    if asked or not active(role, week) then
      return
    end
    asked = true
    announce_question(role, week, scene, line)
  end
  prepare_replies(role, scene)
  vim.defer_fn(ask, ANSWER_WAIT_MS)
  return { on_over = ask }
end

-- a scene speaks after whatever brought it, the voice queues it behind the line playing now, and
-- everything that follows her stage (Claude's output style) hears she moved
local function play(scene, role, week)
  vim.schedule(function()
    if not active(role, week) then
      return
    end
    require("yggdrasil.voice").say(scene, nil, scene_opts(scene, role, week))
    announce_stage()
  end)
end

---The stage of the arc the region's character is in, nil when the character has no arc.
---@param region table|nil a region from yggdrasil.themes, the current one by default
---@return string|nil stage like guarded or devoted
---@return integer|nil permanent bond tier
function M.progress(region)
  local role = arc_of(region or require("yggdrasil.themes").current())
  if not role then
    return nil
  end
  local state, bond = load(role)
  return actions.stage(state, role.arc), #bond.unlocked
end

---Lifetime points for this role, independent of weekly story resets.
function M.affinity(region)
  local role = arc_of(region)
  if not role then
    return 0
  end
  local _, bond = load(role)
  return bond.affinity
end

function M.stage(region)
  return (M.progress(region))
end

-- the clock as the scenes read it
local function now()
  return tonumber(os.date("%w")), --[[@as integer]]
    tonumber(os.date("%H")) --[[@as integer]]
end

---Counts a moment toward the character's approval, stirs her heart and plays the scene it opens, if any, then her
---last call when Friday afternoon came while she still has no fate.
---@param moment string like trial_passed or pr_opened
---@param after_dialogue? fun(play_scene: fun()) keep an earned scene behind its announcement
function M.witness(moment, after_dialogue)
  local role = arc_of(require("yggdrasil.themes").current())
  if not (role and actions.counts(moment, role.arc)) then
    return
  end
  local weekday, hour = now()
  local day = tostring(os.date("%Y-%m-%d"))
  update(role, function(state)
    local next_state, scene = actions.witness(state, moment, role.arc, day)
    local warned, warning = actions.last_call(next_state, weekday, hour)
    local gained = warned.points - state.points
    return warned, { scene = scene, warning = warning, gained = gained }
  end, function(result, week)
    require("yggdrasil.approval.heart").pop(result.gained)
    if result.scene or result.warning then
      local function announce()
        if result.scene then
          play(result.scene, role, week)
        end
        if result.warning then
          play(result.warning, role, week)
        end
      end
      if after_dialogue then
        after_dialogue(announce)
      else
        announce()
      end
    end
  end)
end

---Counts a moment toward the character's approval with no scene and no repaint, for Claude's hooks
---outside the editor: the scene it reached plays the next time the editor checks.
---@param moment string like claude_wrapped
function M.tally(moment)
  local role = arc_of(require("yggdrasil.themes").current())
  if not (role and actions.counts(moment, role.arc)) then
    return
  end
  local day = tostring(os.date("%Y-%m-%d"))
  update(role, function(state)
    return actions.tally(state, moment, role.arc, day)
  end)
end

-- the scenes due when the editor checks, each once: the line Claude's hooks reached outside it,
-- last week remembered on a new week, the last call on Friday afternoon and the seal once Saturday
-- came without her turning
local function checkup()
  local role = arc_of(require("yggdrasil.themes").current())
  if not role then
    return
  end
  local weekday, hour = now()
  update(role, function(state)
    local settled, reached = actions.settle(state, role.arc)
    local next_state, scenes = actions.clock_scenes(settled, weekday, hour)
    if reached then
      table.insert(scenes, 1, reached)
    end
    if #scenes > 0 then
      return next_state, scenes
    end
  end, function(scenes, week)
    for _, scene in ipairs(scenes) do
      play(scene, role, week)
    end
  end)
end

-- the answers given to her scenes this week, one line each
local function answered(state)
  local lines = {}
  for scene, chosen in pairs(state.chose or {}) do
    table.insert(lines, ("  %s: %q  %+d"):format(scene, chosen.answer, chosen.delta))
  end
  table.sort(lines)
  return lines
end

-- where she stands: stage, approval, the next line, what she waits for, the head start, the
-- answers given and what each day was worth
local function report(region, role)
  local state, bond = load(role)
  local top = require("yggdrasil.approval.actions.report")
  local next_unlock = bonds.thresholds[#bond.unlocked + 1]
  local lines = top.progress(state, role.arc, bond.affinity, next_unlock)
  vim.list_extend(lines, { "", "Moved by  " .. top.moved_by(role.arc) })
  for i, week in ipairs(bond.unlocked) do
    local line = require("yggdrasil.voice.continuity").line(region.character, "bond" .. i)
    if line then
      table.insert(lines, week .. "  " .. require("yggdrasil.voice.studio.actions").plain(line))
    end
  end
  for _, key in ipairs({ "doubted", "turned", "devoted" }) do
    if bond.first[key] then
      table.insert(lines, "First " .. key .. " · week of " .. bond.first[key])
    end
  end
  local waiting = actions.waiting_on(state, role.arc)
  if waiting then
    local needs = table.concat(waiting, " or ")
    table.insert(lines, ("She will not turn until this week sees %s"):format(needs))
  end
  if state.head_start then
    table.insert(
      lines,
      ("Started the week at %d, last week ended %s"):format(state.head_start, state.last)
    )
  end
  vim.list_extend(lines, answered(state))
  for _, day in ipairs(actions.by_day(state, role.arc)) do
    table.insert(lines, ("  %s  %+d"):format(day.day, day.points))
  end
  return lines
end

---Shows the character's approval, the stage it puts her in and the next line to cross.
function M.show()
  require("yggdrasil.approval.heart").seen()
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  if not role then
    return vim.notify(
      region.character .. " keeps no count this week",
      vim.log.levels.INFO,
      { title = "Approval" }
    )
  end
  local lines = report(region, role)
  local asking = pending(region, role, (load(role)))
  if asking then
    table.insert(lines, 1, region.character .. " is waiting for your answer, press a")
    table.insert(lines, 2, "")
  end
  local win = require("yggdrasil.ui.panel").open({
    title = region.character .. "  ·  Approval",
    lines = lines,
    footer = asking and "a answer  ·  q close" or nil,
    keys = asking and {
      a = function(_, close)
        close()
        open_question(role)
      end,
    } or nil,
  })
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
end

---Whether the character on screen waits for an answer, read from the saved state only.
---@return boolean
function M.waiting()
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  return role ~= nil and pending(region, role, (load(role))) ~= nil
end

---Opens the question the character left open, or says there is none.
function M.answer()
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  if not (role and open_question(role)) then
    vim.notify(
      region.character .. " asks nothing right now",
      vim.log.levels.INFO,
      { title = "Approval" }
    )
  end
end

---What a click on the heart opens: her question while one waits, else where you stand with her.
function M.click()
  if M.waiting() then
    return M.answer()
  end
  M.show()
end

---The character's approval as one HUD item, read from the saved state only, nil when the week's
---character has no arc.
---@return table|nil item { icon, name, slot, count, desc, use, check }
function M.hub_item()
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  if not role then
    return nil
  end
  local state, bond = load(role)
  local desc = ("%s, %s · affinity %d"):format(
    actions.stage(state, role.arc),
    actions.meter(state, role.arc),
    bond.affinity
  )
  local waiting = actions.waiting_on(state, role.arc)
  if waiting then
    desc = desc .. ", waiting on " .. table.concat(waiting, " or ")
  end
  if pending(region, role, state) then
    desc = desc .. ", waiting for your answer"
  end
  return {
    icon = HEART,
    name = "Approval",
    slot = region.character,
    count = state.points,
    desc = desc .. ".",
    use = M.show,
    check = function()
      return report(region, role)
    end,
  }
end

function M.setup()
  vim.api.nvim_create_user_command("Approval", M.show, {
    desc = "Show the week's character approval and the stage of her arc",
  })
  local group = vim.api.nvim_create_augroup("yggdrasil_approval", { clear = true })
  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    once = true,
    callback = function()
      -- after the morning greeting, so no scene of the clock speaks over it
      vim.defer_fn(checkup, 8000)
    end,
  })
  -- a session left open for days still hears Friday's last call and Saturday's seal when you come
  -- back to it, each scene marks itself played so it never repeats
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = checkup,
  })
end

return M
