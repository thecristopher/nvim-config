-- The heartbeat behind every Yggdrasil animation. One clock drives every tween and ambient loop,
-- so rhythms that share a period land on the same frame and the editor wakes once for all of them.
-- One switch (vim.g.yggdrasil_motion = false or <leader>um) stills everything, one pace
-- (vim.g.yggdrasil_motion_pace, 0.25 to 1) quickens every tween, ambient loops sleep
-- while the terminal is unfocused, and a replaying macro skips straight to the last frame.
local actions = require("yggdrasil.motion.actions")

local M = {}

M.FRAME_MS = 16
M.DURATIONS = actions.DURATIONS

local focused = true

-- every subscriber is { step = fn(now) -> keep, interval, due, ambient? }, keyed by itself
local clock = { timer = nil, epoch = vim.uv.now(), subs = {} }

function M.enabled()
  return vim.g.yggdrasil_motion ~= false and not vim.g.vscode and #vim.api.nvim_list_uis() > 0
end

-- a macro replaying hundreds of mode changes should not start hundreds of fades
local function replaying()
  return vim.fn.reg_executing() ~= ""
end

local function report(err)
  vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Yggdrasil motion" })
end

-- for the callbacks that clean up: one that fails is told, and never takes the clock with it
local function attempt(callback)
  local ok, err = pcall(callback)
  if not ok then
    report(err)
  end
end

local function awake(sub)
  return actions.awake(sub, focused, M.enabled())
end

local function awake_dues()
  local dues = {}
  for sub in pairs(clock.subs) do
    if awake(sub) then
      table.insert(dues, sub.due)
    end
  end
  return dues
end

local tick

-- sleeps until the earliest subscriber is due, or stops the clock when nobody is
local function arm()
  clock.timer = clock.timer or assert(vim.uv.new_timer())
  clock.timer:stop()
  local wait = actions.sleep_for(awake_dues(), vim.uv.now())
  if wait then
    clock.timer:start(wait, 0, vim.schedule_wrap(tick))
  end
end

local function run(sub, now)
  local ok, keep = pcall(sub.step, now)
  if not ok then
    -- dropped before anyone hears of it, so ending the scene never finds it still ticking
    clock.subs[sub] = nil
    report(keep)
    if sub.on_fail then
      attempt(sub.on_fail)
    end
    return
  end
  if keep then
    local interval = vim.g.yggdrasil_full_rate == false
        and math.max(sub.interval, sub.ambient and 75 or 33)
      or sub.interval
    sub.due = actions.next_beat(now, sub.epoch or clock.epoch, interval)
    return
  end
  clock.subs[sub] = nil
end

tick = function()
  local now = vim.uv.now()
  -- callbacks may start new animations, so the ones due are collected before any of them runs
  local due = {}
  for sub in pairs(clock.subs) do
    if awake(sub) and sub.due <= now then
      table.insert(due, sub)
    end
  end
  for _, sub in ipairs(due) do
    if clock.subs[sub] then
      run(sub, now)
    end
  end
  arm()
end

local function handle_for(sub)
  local handle = {}
  function handle:stop()
    if sub then
      clock.subs[sub] = nil
    end
  end
  function handle:running()
    return sub ~= nil and clock.subs[sub] ~= nil
  end
  return handle
end

local function subscribe(sub)
  clock.subs[sub] = true
  arm()
  return handle_for(sub)
end

--- Runs on_frame(eased, raw) from 0 to 1 over duration ms, then on_done. `max_step` is the most ms
--- one tick may count, for an animation that has to be seen whole while the editor is busy. A frame
--- that throws ends it there with on_fail, or with on_done when there is none, so nothing it put on
--- screen is left behind. Only one of the two runs, and only once.
---@param opts { duration?: integer, easing?: string, frame_ms?: integer, max_step?: integer, on_frame: fun(eased: number, raw: number), on_done?: fun(), on_fail?: fun() }
---@return table handle with stop() and running()
function M.tween(opts)
  local duration = actions.paced(opts.duration or 300, vim.g.yggdrasil_motion_pace)
  local easing = opts.easing or "out_cubic"

  local function frame(raw)
    local ok, err = pcall(opts.on_frame, actions.ease(easing, raw), raw)
    if not ok then
      report(err)
      local cleanup = opts.on_fail or opts.on_done
      if cleanup then
        attempt(cleanup)
      end
    end
    return ok
  end

  if not M.enabled() or replaying() or duration <= 0 then
    if frame(1) and opts.on_done then
      opts.on_done()
    end
    return handle_for(nil)
  end

  local started = vim.uv.now()
  local last, elapsed = started, 0
  local frame_ms = opts.frame_ms or M.FRAME_MS
  if not frame(0) then
    return handle_for(nil)
  end

  return subscribe({
    interval = frame_ms,
    due = actions.next_beat(started, clock.epoch, frame_ms),
    step = function(now)
      elapsed = actions.advance(elapsed, now - last, opts.max_step)
      last = now
      local raw = actions.progress(elapsed, duration)
      if not frame(raw) then
        return false
      end
      if raw < 1 then
        return true
      end
      if opts.on_done then
        opts.on_done()
      end
      return false
    end,
  })
end

--- An ambient loop that ticks with the milliseconds since it began, until stopped or on_tick
--- returns false. It sleeps out of focus unless unfocused is set, for scenes meant to be watched
--- while another app is in front.
--- Set from_start for fixed holds measured from this loop's first frame. A tick that throws stops
--- it and runs on_fail, for a scene that has to give the screen back.
---@param opts { interval?: integer, from_start?: boolean, unfocused?: boolean, on_tick: fun(elapsed: integer): (boolean|nil), on_fail?: fun() }
---@return table handle with stop() and running()
function M.loop(opts)
  -- no early bail on enabled(), the UI may not be attached yet while init.lua runs
  local started = vim.uv.now()
  return subscribe({
    ambient = true,
    epoch = opts.from_start and started or nil,
    unfocused = opts.unfocused,
    on_fail = opts.on_fail,
    interval = opts.interval or 50,
    due = started,
    step = function(now)
      return opts.on_tick(now - started) ~= false
    end,
  })
end

-- fades one highlight group's colors toward new attrs, cancelling any fade already running on it
local group_fades = {}
function M.fade_hl(name, target, opts)
  opts = opts or {}
  if group_fades[name] then
    group_fades[name]:stop()
  end
  local from = vim.api.nvim_get_hl(0, { name = name, link = false })
  target = vim.deepcopy(target)
  for _, key in ipairs({ "fg", "bg", "sp" }) do
    if type(target[key]) == "string" then
      target[key] = actions.to_int(target[key])
    end
  end
  group_fades[name] = M.tween({
    duration = opts.duration or 160,
    easing = opts.easing or "out_cubic",
    on_frame = function(t)
      vim.api.nvim_set_hl(0, name, actions.mix_hl(from, target, t))
    end,
  })
end

function M.toggle()
  vim.g.yggdrasil_motion = vim.g.yggdrasil_motion == false
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMotion", modeline = false })
  local words = require("yggdrasil.franchise").current().words
  vim.notify(
    vim.g.yggdrasil_motion and words.motion_on or words.motion_off,
    vim.log.levels.INFO,
    { title = "Motion" }
  )
end

-- the plugins that animate on their own (snacks scroll and indent, mini.animate, the smear
-- trail) follow the same switch, so <leader>um and an expedition still everything at once
local function follow_plugins()
  local on = vim.g.yggdrasil_motion ~= false
  vim.g.snacks_animate = on
  vim.g.minianimate_disable = not on
  -- only when smear already loaded, requiring it here would load the plugin early
  local smear = package.loaded["smear_cursor"]
  if smear then
    -- a Ghostty shader already draws the trail on the GPU, two trails would fight
    smear.enabled = on and not require("yggdrasil.terminal").draws_cursor_trail()
  end
end

--- Tells whether the terminal is in front.
---@return boolean
function M.focused()
  return focused
end

local function set_focus(value)
  return function()
    focused = value
    arm()
  end
end

function M.counts()
  local live, ambient = 0, 0
  for sub in pairs(clock.subs) do
    if awake(sub) then
      if sub.ambient then
        ambient = ambient + 1
      else
        live = live + 1
      end
    end
  end
  return live, ambient
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_motion", { clear = true })
  vim.api.nvim_create_autocmd("FocusLost", { group = group, callback = set_focus(false) })
  vim.api.nvim_create_autocmd("FocusGained", { group = group, callback = set_focus(true) })
  -- loops subscribed before the UI attached, or while motion was off, start ticking here
  vim.api.nvim_create_autocmd("UIEnter", { group = group, callback = arm })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilMotion",
    callback = function()
      follow_plugins()
      arm()
    end,
  })
  -- smear and mini.animate load late, a switch set before they arrived reaches them here
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "VeryLazy",
    once = true,
    callback = follow_plugins,
  })
  vim.api.nvim_create_user_command("Motion", M.toggle, { desc = "Toggle Yggdrasil animations" })
end

return M
