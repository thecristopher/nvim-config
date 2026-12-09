-- The week's character keeps count of how you work: green tests, CI, pushes and PRs win her over,
-- failures cost you. Her approval picks the stage of her arc her lines come from, and crossing a
-- line plays its scene once. Only a region whose script has an `arc` keeps count.
-- `:Approval` shows where you stand.
local actions = require("yggdrasil.approval.actions")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_approval.json"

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
  local ok, lines = pcall(vim.fn.readfile, state_file)
  local decoded_ok, saved = pcall(vim.json.decode, ok and table.concat(lines, "\n") or "")
  local week = require("yggdrasil.franchise").week()
  return actions.current(decoded_ok and saved or nil, week, role)
end

local function save(state)
  require("yggdrasil.utils").write_state(state_file, { vim.json.encode(state) })
end

-- a scene speaks after whatever brought it, the voice queues it behind the line playing now
local function play(scene)
  vim.schedule(function()
    require("yggdrasil.voice").say(scene)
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

---Counts a moment toward the character's approval and plays the scene it opens, if any.
---@param moment string like trial_passed or pr_opened
function M.witness(moment)
  if not actions.DELTAS[moment] then
    return
  end
  local role = arc_of(require("yggdrasil.themes").current())
  if not role then
    return
  end
  local state, scene = actions.witness(load(role.key), moment, role.arc)
  save(state)
  if scene then
    play(scene)
  end
end

-- a week that reached Saturday without her turning stays in the dark, said once
local function seal_if_late()
  local role = arc_of(require("yggdrasil.themes").current())
  if not role then
    return
  end
  local weekday = tonumber(os.date("%w")) --[[@as integer]]
  local state, scene = actions.seal(load(role.key), weekday)
  if scene then
    save(state)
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
  local text = ("%s: %s, approval %d"):format(
    region.character,
    actions.stage(state, role.arc),
    state.points
  )
  if next_line then
    text = text .. (", next stage at %d"):format(next_line)
  end
  vim.notify(text, vim.log.levels.INFO, { title = "Approval" })
end

function M.setup()
  vim.api.nvim_create_user_command("Approval", M.show, {
    desc = "Show the week's character approval and the stage of her arc",
  })
  vim.api.nvim_create_autocmd("UIEnter", {
    group = vim.api.nvim_create_augroup("yggdrasil_approval", { clear = true }),
    once = true,
    callback = function()
      -- after the morning greeting, so the sealed scene never speaks over it
      vim.defer_fn(seal_if_late, 8000)
    end,
  })
end

return M
