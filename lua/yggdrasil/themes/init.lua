-- Region switcher: one region per week, recolors catppuccin, and lets you
-- browse regions live with <leader>jr. Everything else follows the ColorScheme event.
local actions = require("yggdrasil.themes.actions")
local motion = require("yggdrasil.motion")
local blend = require("yggdrasil.motion.actions")

local M = {}

local state_file = vim.fn.stdpath("state") .. "/yggdrasil_region"

local function today()
  return tostring(os.date("%Y-%m-%d"))
end

local function this_week()
  return require("yggdrasil.franchise").week()
end

-- the region picked this week, nil when nothing was picked or the pick belongs to another week
local function read_choice()
  local ok, lines = pcall(vim.fn.readfile, state_file, "", 1)
  return actions.choice_for(ok and lines[1] or nil, this_week())
end

local function save(name)
  require("yggdrasil.utils").write_state(state_file, { actions.encode_choice(this_week(), name) })
end

-- the region vim.g.yggdrasil_rotation hands this week, when its turn is in the franchise in use
local function rotation_pick()
  local franchise = require("yggdrasil.franchise")
  local turn = franchise.rotation()
  if not (turn and turn.franchise == franchise.name()) then
    return nil
  end
  if not vim.tbl_contains(actions.names(), turn.region) then
    return nil
  end
  return turn.region
end

-- the next world on the route when the franchise has one, any of its regions otherwise
local function of_the_week()
  local franchise = require("yggdrasil.franchise")
  local dates = require("yggdrasil.franchise.actions")
  local week = dates.week_number(dates.read_date(this_week()))
  return require("yggdrasil.franchise.universe").of_the_week(franchise.current(), week)
    or actions.of_the_week(this_week(), franchise.name(), actions.names())
end

-- the lit copies of a region, one per phase, so palette() stays cheap on every frame
local lit_cache = {}

local daylight_file = vim.fn.stdpath("state") .. "/yggdrasil_daylight"

--- The phase held today with :Daylight, nil while the hour decides.
---@return string|nil
function M.daylight_pick()
  local ok, lines = pcall(vim.fn.readfile, daylight_file, "", 1)
  return actions.phase_choice_for(ok and lines[1] or nil, today())
end

--- Whether the light turns at all, vim.g.yggdrasil_daylight = false keeps the plain day.
---@return boolean
function M.daylight_on()
  return vim.g.yggdrasil_daylight ~= false
end

-- the phase held today, or the one the hour brings
local function hour_phase()
  return actions.phase_named(M.daylight_pick())
    or actions.phase(tonumber(os.date("%H")) --[[@as integer]])
end

-- the region as the hour lights it, vim.g.yggdrasil_daylight = false keeps it at noon all day
local function in_daylight(region)
  local phase = M.daylight_on() and hour_phase() or actions.phase_named("noon") --[[@as table]]
  local key = actions.daylight_key(require("yggdrasil.franchise").name(), region.name, phase.phase)
  lit_cache[key] = lit_cache[key] or actions.daylight(region, phase)
  return lit_cache[key]
end

function M.current()
  return in_daylight(
    actions.resolve(vim.g.yggdrasil_region or read_choice() or rotation_pick() or of_the_week())
  )
end

function M.palette()
  return M.current().palette
end

-- the colorscheme spec hands us its static opts, we only swap the colors
function M.catppuccin_opts(base_opts, region)
  local opts = vim.deepcopy(base_opts)
  opts.color_overrides = { mocha = region.palette }
  -- a franchise whose syntax signature writes upright (a typewriter has no italics) strips them all
  local syntax = require("yggdrasil.skin").current().syntax or {}
  opts.no_italic = syntax.italic == false
  -- one cache per franchise and region, so previewing regions loads compiled colors instead of
  -- recompiling, and two franchises never share a region's compiled colors
  opts.compile_path = vim.fn.stdpath("cache")
    .. "/catppuccin/"
    .. require("yggdrasil.franchise").name()
    .. "/"
    .. region.name
    .. (region.phase and ("_" .. region.phase) or "")
  return opts
end

local function load_colorscheme(region)
  -- the compiler caches the options it first saw, so it would keep writing to the first region's path
  require("yggdrasil.themes.loader").load(M.catppuccin_opts(M.base_opts or {}, region))
end

-- every group starts at its old color and drifts to the new one, so the sky turns instead of blinking
local crossfade
local function fade_into(region, duration)
  if crossfade then
    crossfade:stop()
  end
  local before = vim.api.nvim_get_hl(0, {})
  load_colorscheme(region)
  local after = vim.api.nvim_get_hl(0, {})
  local names = blend.changed_groups(before, after)

  crossfade = motion.tween({
    duration = duration,
    easing = "in_out_sine",
    frame_ms = 33,
    on_frame = function(t)
      for _, name in ipairs(names) do
        vim.api.nvim_set_hl(0, name, blend.mix_hl(before[name], after[name], t))
      end
    end,
    -- plugins that cache colors read them at ColorScheme, which fired before the fade began
    on_done = function()
      vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilRegionSettled", modeline = false })
    end,
  })
end

-- opts.save = false previews without keeping it for the rest of the week, opts.announce shows the
-- region banner
function M.apply(name, opts)
  opts = opts or {}
  local region = in_daylight(actions.resolve(name))
  vim.g.yggdrasil_region = region.name
  -- the region's own frames and glyphs go on before the colors, which plugins read at ColorScheme
  require("yggdrasil.skin").follow_region(region)
  -- a preview changes the colors but not the day's region, slow followers like Ghostty wait it out
  M.previewing = opts.save == false and not opts.drift
  if opts.save ~= false then
    save(region.name)
  end

  -- the new region's character greets you once its colors are in place, registered before the fade
  -- since a stilled fade settles at once
  if opts.announce then
    vim.api.nvim_create_autocmd("User", {
      pattern = "YggdrasilRegionSettled",
      once = true,
      callback = function()
        require("yggdrasil.voice").say("region_arrived")
      end,
    })
  end
  if not M.painted then
    M.painted = true
    load_colorscheme(region)
  else
    fade_into(region, opts.duration or 650)
  end
  -- the HUD shows the region and its champion, so it redraws when it is open
  require("yggdrasil.hud").refresh(true)
  -- the HUD raises the new world itself, with its name under it
  if opts.announce and not require("yggdrasil.hud.tree").showing() then
    require("yggdrasil.banner").region(region)
  end
end

function M.cycle()
  M.apply(actions.next_name(M.current().name), { announce = true })
end

function M.pick()
  local original = M.current().name
  local confirmed = false

  local items = {}
  for index, region in ipairs(actions.regions()) do
    table.insert(
      items,
      { idx = index, text = region.title .. " " .. region.tagline, region = region }
    )
  end

  Snacks.picker({
    title = require("yggdrasil.franchise").current().words.region_prompt,
    items = items,
    layout = { preset = "select" },
    format = function(item)
      local marker = item.region.name == original and "󰄳 " or "  "
      return {
        { marker, "SnacksPickerIcon" },
        { ("%-23s"):format(item.region.title), "SnacksPickerFile" },
        { item.region.tagline, "SnacksPickerComment" },
      }
    end,
    -- repaint while you scroll so you see the region before committing to it
    on_change = function(_, item)
      if item then
        M.apply(
          item.region.name,
          { save = false, duration = require("yggdrasil.motion").DURATIONS.quick }
        )
      end
    end,
    confirm = function(picker, item)
      confirmed = true
      picker:close()
      if item then
        M.apply(item.region.name, { announce = item.region.name ~= original })
      end
    end,
    on_close = function()
      if not confirmed then
        vim.schedule(function()
          M.apply(original, { duration = require("yggdrasil.motion").DURATIONS.quick })
        end)
      end
    end,
  })
end

-- one region all week: the one picked this week, the rotation's turn or the week's own, and
-- vim.g.yggdrasil_region pins one
local function starting_region()
  if M.pinned then
    return vim.g.yggdrasil_region
  end
  return read_choice() or rotation_pick() or of_the_week()
end

--- Moves into the new franchise's world after :Franchise, announcing where you landed.
function M.follow_franchise()
  M.apply(starting_region(), { announce = true })
end

-- the phase the colors wear now, checked every few minutes so the light turns with the hour
local worn_phase
local DAYLIGHT_CHECK_MS = 5 * 60 * 1000
-- the light turns slowly, like the sky
local DAYLIGHT_FADE_MS = 6000

local function follow_daylight(duration)
  local phase = hour_phase().phase
  if worn_phase == phase or not M.daylight_on() then
    return
  end
  local first = worn_phase == nil
  worn_phase = phase
  if not first then
    M.apply(M.current().name, { save = false, drift = true, duration = duration })
  end
end

--- Repaints the region after the daylight switch flips: the hour's light or the plain day.
function M.relight()
  worn_phase = M.daylight_on() and hour_phase().phase or nil
  local quick = require("yggdrasil.motion").DURATIONS.quick
  M.apply(M.current().name, { save = false, drift = true, duration = quick })
end

local function warn_daylight_off()
  vim.notify(
    "The light is off: vim.g.yggdrasil_daylight = false keeps the plain day",
    vim.log.levels.WARN,
    { title = "Region" }
  )
end

--- Holds a phase of the day until midnight, "auto" lets the hour decide again.
---@param name string a phase from actions.phase_names() or "auto"
function M.set_daylight(name)
  if not M.daylight_on() then
    return warn_daylight_off()
  end
  if name ~= "auto" and not actions.phase_named(name) then
    vim.notify(
      ("No phase of the day is called %s"):format(name),
      vim.log.levels.WARN,
      { title = "Region" }
    )
    return
  end
  require("yggdrasil.utils").write_state(daylight_file, { actions.encode_choice(today(), name) })
  follow_daylight(require("yggdrasil.motion").DURATIONS.quick)
end

--- Picks the phase the colors wear: one held until midnight, or Auto to follow the hour.
function M.pick_daylight()
  if not M.daylight_on() then
    return warn_daylight_off()
  end
  local held = M.daylight_pick() or "auto"
  local items = {}
  for index, name in ipairs(vim.list_extend({ "auto" }, actions.phase_names())) do
    table.insert(items, { idx = index, text = name, phase = name })
  end

  Snacks.picker({
    title = "Daylight",
    items = items,
    layout = { preset = "select" },
    format = function(item)
      local marker = item.phase == held and "󰄳 " or "  "
      return {
        { marker, "SnacksPickerIcon" },
        { ("%-8s"):format(item.phase), "SnacksPickerFile" },
        { actions.PHASE_LABELS[item.phase] or "", "SnacksPickerComment" },
      }
    end,
    confirm = function(picker, item)
      picker:close()
      if item then
        M.set_daylight(item.phase)
      end
    end,
  })
end

function M.setup(base_opts)
  M.base_opts = base_opts
  follow_daylight()
  vim.fn.timer_start(DAYLIGHT_CHECK_MS, function()
    follow_daylight(DAYLIGHT_FADE_MS)
  end, { ["repeat"] = -1 })
  M.pinned = vim.g.yggdrasil_region ~= nil
  -- the day's region stays for the whole session, traveling between repos never changes it.
  -- It came from the state file or from the date, so there is nothing new to save
  M.apply(starting_region(), { save = false })

  vim.api.nvim_create_user_command("Region", function(cmd)
    if cmd.args == "" then
      return M.pick()
    end
    if not vim.tbl_contains(actions.names(), cmd.args) then
      local open = table.concat(actions.names(), ", ")
      vim.notify(
        ("%s is not open, choose %s"):format(cmd.args, open),
        vim.log.levels.WARN,
        { title = "Region" }
      )
      return
    end
    M.apply(cmd.args, { announce = true })
  end, {
    nargs = "?",
    complete = function()
      return actions.names()
    end,
    desc = "Switch region theme",
  })

  vim.api.nvim_create_user_command("Daylight", function(cmd)
    if cmd.args == "" then
      return M.pick_daylight()
    end
    M.set_daylight(cmd.args)
  end, {
    nargs = "?",
    complete = function()
      return vim.list_extend({ "auto" }, actions.phase_names())
    end,
    desc = "Hold a phase of the day or let the hour decide",
  })
end

return M
