-- The week's character keeps count of how you work: green tests, CI, pushes and PRs win her over,
-- failures cost you. Her approval picks the stage of her arc her lines come from, and crossing a
-- line plays its scene once, and so do Friday's last call and Monday's memory of last week. Only a
-- region whose script has an `arc` keeps count.
-- `:Approval` shows where you stand.
local actions = require("yggdrasil.approval.actions")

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
  return actions.current(saved, require("yggdrasil.franchise").week(), role)
end

local function save(state)
  require("yggdrasil.utils").write_state(state_file, { vim.json.encode(state) })
end

-- a scene speaks after whatever brought it, the voice queues it behind the line playing now, and
-- everything that follows her stage (Claude's output style) hears she moved
local function play(scene)
  vim.schedule(function()
    require("yggdrasil.voice").say(scene)
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilApprovalStage", modeline = false })
  end)
end

---The stage of the arc the region's character is in, nil when the character has no arc.
---@param region table|nil a region from yggdrasil.themes, the current one by default
---@return string|nil stage like guarded or devoted
function M.stage(region)
  local role = arc_of(region or require("yggdrasil.themes").current())
  if not role then
    return nil
  end
  return actions.stage(load(role.key), role.arc)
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
  local state, scene = actions.witness(load(role.key), moment, role.arc, day)
  local warned_state, warning = actions.last_call(state, weekday, hour)
  save(warned_state)
  require("yggdrasil.utils").refresh_statusline()
  if scene then
    play(scene)
  end
  if warning then
    play(warning)
  end
end

---Counts a moment toward the character's approval with no scene and no repaint, for Claude's hooks
---outside the editor: the scene it reached plays the next time the editor checks.
---@param moment string like claude_wrapped
function M.tally(moment)
  local role = arc_of(require("yggdrasil.themes").current())
  if not (role and actions.counts(moment, role.arc)) then
    return
  end
  save(actions.tally(load(role.key), moment, role.arc, tostring(os.date("%Y-%m-%d"))))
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
  local state, reached = actions.settle(load(role.key), role.arc)
  local clock
  state, clock = actions.clock_scenes(state, weekday, hour)
  local scenes = clock
  if reached then
    table.insert(scenes, 1, reached)
  end
  if #scenes == 0 then
    return
  end
  save(state)
  for _, scene in ipairs(scenes) do
    play(scene)
  end
end

---Shows the character's approval, the stage it puts her in and the next line to cross.
function M.show()
  local region = require("yggdrasil.themes").current()
  local role = arc_of(region)
  if not role then
    return vim.notify(region.character .. " keeps no count this week", vim.log.levels.INFO)
  end
  local state = load(role.key)
  local next_line = actions.next_line(state, role.arc)
  local lines = {
    ("%s: %s, approval %d"):format(region.character, actions.stage(state, role.arc), state.points),
  }
  if next_line then
    lines[1] = lines[1] .. (", next stage at %d"):format(next_line)
  end
  local waiting = actions.waiting_on(state, role.arc)
  if waiting then
    local needs = table.concat(waiting, " or ")
    table.insert(lines, ("She will not turn until this week sees %s"):format(needs))
  end
  for _, day in ipairs(actions.by_day(state, role.arc)) do
    table.insert(lines, ("  %s  %+d"):format(day.day, day.points))
  end
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Approval" })
end

---The character's approval in the statusline, colored by her stage, empty when she has no arc.
---@return string
function M.statusline()
  local role = arc_of(require("yggdrasil.themes").current())
  if not role then
    return ""
  end
  local state = load(role.key)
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
