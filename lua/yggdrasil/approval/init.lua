-- The week's character keeps count of how you work: green tests, CI, pushes and PRs win her over,
-- failures cost you. Her approval picks the stage of her arc her lines come from, and crossing a
-- line plays its scene once, and so do Friday's last call and Monday's memory of last week. Only a
-- region whose script has an `arc` keeps count.
-- `:Approval` shows where you stand.
local actions = require("yggdrasil.approval.actions")

local bonds = require("yggdrasil.approval.bonds")
local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_approval.json"
-- nf-fa-heart, the counter's mark in the statusline
local HEART = "\u{f004}"
-- nf-md-sword, she reached the turn and waits for what her arc still needs
local WAITING = "\u{f04e5}"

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
      vim.notify("Could not save approval", vim.log.levels.WARN)
    elseif after and result and active(role, week) then
      require("yggdrasil.utils").refresh_statusline()
      after(result, week)
    end
  end)
  if not finished and not after and #vim.api.nvim_list_uis() == 0 then
    vim.wait(700, function()
      return finished
    end, 10)
  end
end

local play

-- how long the answers wait for her line to start before they are offered anyway, and how long
-- after it starts they show, so her words come first
local ANSWER_WAIT_MS = 90000
local ANSWER_POLL_MS = 500
local ANSWER_AFTER_MS = 1500

-- her reply to the answer picked, then the scene the answer took her to, if any
local function answer(region, role, scene, choice, index)
  update(role, function(state)
    if not actions.can_choose(state, scene) then
      return
    end
    local next_state, reached =
      actions.settle(actions.choose(state, scene, choice, index), role.arc)
    return next_state, { reached = reached }
  end, function(result, week)
    require("yggdrasil.voice.dialogue").write(region.character, choice.reply)
    if result.reached then
      play(result.reached, role, week)
    end
  end)
end

-- the answers Cris may give to a scene, in a menu framed by the skin, once her line is heard.
-- Closing it answers nothing
local function ask(region, role, scene, choices, week)
  local title = require("yggdrasil.skin").title(region.character)
  vim.ui.select(choices, {
    prompt = title,
    format_item = function(choice)
      return choice.answer
    end,
  }, function(choice, index)
    if choice and index and active(role, week) then
      answer(region, role, scene, choice, index)
    end
  end)
end

-- waits for the scene's line to start (it may queue behind another one), then offers the answers
local function offer(scene, before, week)
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  if not role then
    return
  end
  local state = load(role)
  local lore = require("yggdrasil.franchise").current()
  local stage = actions.stage(state, role.arc)
  local choices = actions.choices_for(lore.choices, region.name, stage, scene)
  if not (choices and actions.can_choose(state, scene)) then
    return
  end
  local voice = require("yggdrasil.voice")
  local waited = 0
  local function poll()
    if not active(role, week) then
      return
    end
    local said = voice.last()
    local heard = said ~= before and said and said.moment == scene
    if heard or waited >= ANSWER_WAIT_MS then
      return vim.defer_fn(function()
        if active(role, week) then
          ask(region, role, scene, choices, week)
        end
      end, ANSWER_AFTER_MS)
    end
    waited = waited + ANSWER_POLL_MS
    vim.defer_fn(poll, ANSWER_POLL_MS)
  end
  poll()
end

-- a scene speaks after whatever brought it, the voice queues it behind the line playing now, and
-- everything that follows her stage (Claude's output style) hears she moved. A scene with answers
-- offers them once her line is heard
function play(scene, role, week)
  vim.schedule(function()
    if not active(role, week) then
      return
    end
    local voice = require("yggdrasil.voice")
    local before = voice.last()
    voice.say(scene)
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilApprovalStage", modeline = false })
    offer(scene, before, week)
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

-- Wardrobe previews can run while another franchise is active.
function M.triss_armor()
  local lore = require("yggdrasil.franchise.actions").lore("elizabeth")
  local _, bond = load({ key = "elizabeth/limgrave", arc = lore.script.limgrave.arc })
  return bond.affinity >= bonds.thresholds[2]
end

function M.stage(region)
  return (M.progress(region))
end

-- the clock as the scenes read it
local function now()
  return tonumber(os.date("%w")), --[[@as integer]]
    tonumber(os.date("%H")) --[[@as integer]]
end

---Counts a moment toward the character's approval and plays the scene it opens, if any, then her
---last call when Friday afternoon came while she still has no fate.
---@param moment string like trial_passed or pr_opened
function M.witness(moment)
  local role = arc_of(require("yggdrasil.themes").current())
  if not (role and actions.counts(moment, role.arc)) then
    return
  end
  local weekday, hour = now()
  local day = tostring(os.date("%Y-%m-%d"))
  update(role, function(state)
    local next_state, scene = actions.witness(state, moment, role.arc, day)
    local warned, warning = actions.last_call(next_state, weekday, hour)
    return warned, { scene, warning }
  end, function(scenes, week)
    if scenes[1] then
      play(scenes[1], role, week)
    end
    if scenes[2] then
      play(scenes[2], role, week)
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
  local next_line = actions.next_line(state, role.arc)
  local lines = {
    ("%s: %s, approval %d"):format(region.character, actions.stage(state, role.arc), state.points),
  }
  if next_line then
    lines[1] = lines[1] .. (", next stage at %d"):format(next_line)
  end
  local next_unlock = bonds.thresholds[#bond.unlocked + 1]
  table.insert(
    lines,
    ("Lifetime affinity %d%s"):format(
      bond.affinity,
      next_unlock and (", next memory at " .. next_unlock) or ""
    )
  )
  if role.key == "elizabeth/limgrave" then
    table.insert(
      lines,
      bond.unlocked[2] and "Armor unlocked · :TrissOutfit armor" or "Armor unlocks at 90 affinity"
    )
  end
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
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  if not role then
    return vim.notify(region.character .. " keeps no count this week", vim.log.levels.INFO)
  end
  local lines = report(region, role)
  local win = require("yggdrasil.ui.panel").open({
    title = "Approval",
    lines = lines,
    width = 84,
    height = #lines + 3,
  })
  vim.wo[win].wrap = true
  vim.wo[win].linebreak = true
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
  return {
    icon = HEART,
    name = region.character,
    slot = "Approval",
    count = state.points,
    desc = desc .. ".",
    use = M.show,
    check = function()
      return report(region, role)
    end,
  }
end

---The character's approval in the statusline, colored by her stage, empty when she has no arc.
---@return string
function M.statusline()
  local role = arc_of(require("yggdrasil.themes").current())
  if not role then
    return ""
  end
  local state = load(role)
  local text = ("%%#YggApproval%s#%s %s"):format(
    actions.stage(state, role.arc),
    HEART,
    actions.meter(state, role.arc)
  )
  if actions.waiting_on(state, role.arc) then
    text = text .. " " .. WAITING
  end
  return text
end

-- colder while she keeps her distance, warmer as she comes closer
local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  local colors = { guarded = p.overlay1, thawing = p.peach, turned = p.pink, devoted = p.red }
  for stage, color in pairs(colors) do
    vim.api.nvim_set_hl(0, "YggApproval" .. stage, { fg = color, bg = p.surface0, bold = true })
  end
end

function M.setup()
  define_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("yggdrasil_approval_colors", { clear = true }),
    callback = define_highlights,
  })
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
