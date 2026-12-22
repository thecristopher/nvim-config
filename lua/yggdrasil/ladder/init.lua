-- The week's boss ladder for a region whose lore has one (`ladders`): Monday's boss is the gentlest
-- and Friday's the deadliest, the weekend stays on the last. Failures cut your health, harder each
-- rung, successes mend it, more as the character warms to you. Falling to zero is YOU DIED, the
-- runes left as a bloodstain and the character reviving you, never a block on the work.
-- `:Ladder` shows the week.
local actions = require("yggdrasil.ladder.actions")

local M = {}

-- the statusline's own groups carry its background, the HUD has one for each condition
local HUD_LOOK = { fine = "YggHudFine", hurt = "YggHudCaution", danger = "YggHudDanger" }

-- the bar has room for the boss's name from here on, under it only for the health
local NAMED_FROM = 170

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_ladder.json"

local function today()
  return tostring(os.date("%Y-%m-%d"))
end

local function weekday()
  return tonumber(os.date("%w")) --[[@as integer]]
end

-- the region's ladder, nil when its lore gives it none
local function ladder_of()
  local lore = require("yggdrasil.franchise").current()
  local region = require("yggdrasil.themes").current()
  return (lore.ladders or {})[region.name]
end

local function load()
  return actions.current(require("yggdrasil.utils").read_json_state(state_file), today())
end

local function save(state)
  require("yggdrasil.utils").write_state(state_file, { vim.json.encode(state) })
end

---Today's boss on the region's ladder, nil when the region has no ladder.
---@return string|nil
function M.boss()
  local ladder = ladder_of()
  return ladder and actions.boss(ladder, weekday()) or nil
end

---The week's bosses from today's on, for the studio to cache their voices. Empty without a ladder.
---@return string[]
function M.foes()
  local ladder = ladder_of()
  return ladder and actions.ahead(ladder, weekday()) or {}
end

-- today's boss says something in its own voice, after the line that brought it on
local function boss_says(moment, opts)
  vim.schedule(function()
    require("yggdrasil.voice").say(moment, nil, opts)
  end)
end

-- the death: the boss gloats, the banner takes the runes and the character brings you back right
-- after the boss is done
local function die(boss)
  vim.schedule(function()
    local spoke =
      require("yggdrasil.voice").say("boss_won", nil, { as = boss, next = { moment = "revived" } })
    require("yggdrasil.banner").show("died", {
      subtitle = require("yggdrasil.franchise").line("ladder.died", { boss = boss }),
      sound = not spoke,
    })
  end)
end

---Counts a moment against your health on the ladder: a failure is a blow from today's boss, a
---success mends you. Does nothing for a region without a ladder.
---@param moment string like trial_failed or ci_passed
function M.witness(moment)
  local ladder = ladder_of()
  if not ladder or not (actions.HITS[moment] or actions.HEALS[moment]) then
    return
  end
  local rung = actions.rung(weekday(), #ladder)
  local stage = require("yggdrasil.approval").stage()
  local before = load()
  local state, change, died = actions.take(before, moment, rung, stage)
  if not change then
    return
  end
  save(state)
  require("yggdrasil.utils").refresh_statusline()
  if died then
    return die(ladder[rung])
  end
  if change < 0 and actions.taunts(before.health, state.health, math.random()) then
    boss_says("boss_struck", { as = ladder[rung] })
  end
end

-- today's boss makes its entrance once a day, after the morning greeting
local function enter()
  local boss = M.boss()
  local state = load()
  if not boss or state.entered then
    return
  end
  state.entered = true
  save(state)
  boss_says("boss_entered", { as = boss })
end

---The statusline piece: today's boss where it fits, your health in its condition's color and today's
---deaths. Empty for a region without a ladder.
---@param columns? integer how wide the editor is
---@return string
function M.statusline(columns)
  local boss = M.boss()
  if not boss then
    return ""
  end
  local state = load()
  local condition = actions.condition(state.health)
  local name = (columns or 0) >= NAMED_FROM and boss .. " " or ""
  local text = ("%%#YggLadder%s#%s󰋑 %d"):format(condition, name, state.health)
  if state.deaths > 0 then
    text = text .. (" ×%d"):format(state.deaths)
  end
  return text
end

---Shows the week's ladder, today's rung marked, with your health and deaths.
function M.show()
  local ladder = ladder_of()
  if not ladder then
    return vim.notify("No boss ladder in this region", vim.log.levels.INFO, { title = "Ladder" })
  end
  local rung = actions.rung(weekday(), #ladder)
  local lines = {}
  for index, boss in ipairs(ladder) do
    table.insert(lines, ("%s %d. %s"):format(index == rung and "▶" or " ", index, boss))
  end
  local state = load()
  table.insert(
    lines,
    ("Health %d/%d, deaths today %d"):format(state.health, actions.MAX, state.deaths)
  )
  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Ladder" })
end

---The HUD's Today item: today's boss, your health and today's deaths, nil without a ladder.
---@return table|nil
function M.hub_item()
  local boss = M.boss()
  if not boss then
    return nil
  end
  local state = load()
  local health = ("Health %d/%d, deaths today %d"):format(state.health, actions.MAX, state.deaths)
  return {
    icon = "󰋑",
    icon_hl = HUD_LOOK[actions.condition(state.health)],
    name = boss,
    slot = "Ladder",
    count = state.deaths > 0 and state.deaths or nil,
    desc = ("Today's boss. %s."):format(health),
    use = M.show,
    check = function()
      return { boss, "", health }
    end,
  }
end

local function define_highlights()
  local p = require("yggdrasil.themes").palette()
  local colors = { fine = p.green, hurt = p.peach, danger = p.red }
  for condition, color in pairs(colors) do
    vim.api.nvim_set_hl(0, "YggLadder" .. condition, { fg = color, bg = p.surface1, bold = true })
  end
end

function M.setup()
  define_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("yggdrasil_ladder", { clear = true }),
    callback = define_highlights,
  })
  vim.api.nvim_create_autocmd("UIEnter", {
    group = vim.api.nvim_create_augroup("yggdrasil_ladder_entrance", { clear = true }),
    once = true,
    callback = function()
      -- after the morning greeting and the week's sealed scene, so nobody talks over them
      vim.defer_fn(enter, 10000)
    end,
  })
  vim.api.nvim_create_user_command("Ladder", M.show, {
    desc = "Show the week's boss ladder, your health and today's deaths",
  })
end

return M
