--- Plays one finite gesture per visible surface with the shared motion clock.
local M = {}
local api = vim.api
local profiles = require("yggdrasil.voice.motion.profiles")
local assets = require("yggdrasil.voice.motion.assets")
local sessions = {}

local function layer(slot, pose)
  return "gesture_" .. slot .. "_" .. pose
end

local function rest(session)
  if session.handle then
    session.handle:stop()
    session.handle = nil
  end
  local portrait = require("yggdrasil.hud.portrait")
  for pose in pairs(session.layers) do
    portrait.close(layer(session.slot, pose))
  end
  session.layers = {}
  session.current = "neutral"
end

--- Releases all image placements owned by a surface.
---@param slot string
function M.close(slot)
  local session = sessions[slot]
  sessions[slot] = nil
  if session then
    rest(session)
  end
  require("yggdrasil.hud.portrait").close(slot)
end

--- Stops active gestures and leaves each original expression visible.
function M.settle()
  for _, session in pairs(sessions) do
    rest(session)
  end
end

local function prepare(session)
  local portrait = require("yggdrasil.hud.portrait")
  for pose, path in pairs(session.sheet.frames) do
    local anchor = vim.tbl_extend("force", session.anchor, { zindex = session.z - 1 })
    portrait.show(session.win, path, anchor, layer(session.slot, pose))
    session.layers[pose] = true
  end
end

local function display(session, pose)
  if session.current == pose then
    return
  end
  local portrait = require("yggdrasil.hud.portrait")
  if pose ~= "neutral" then
    portrait.layer(layer(session.slot, pose), session.z + 1)
  end
  if session.current ~= "neutral" then
    portrait.layer(layer(session.slot, session.current), session.z - 1)
  end
  session.current = pose
end

local function play(session, opts)
  local motion = require("yggdrasil.motion")
  local profile = opts.profile or session.sheet.face
  if not session.sheet.ready or not profiles.has(profile) or not motion.enabled() then
    rest(session)
    return
  end
  if session.handle then
    session.handle:stop()
  end
  if not next(session.layers) then
    prepare(session)
  end
  display(session, "neutral")
  local spec = opts.hero and require("yggdrasil.voice.characters").get(opts.hero)
  local speed = opts.speed or 1
  local interval = math.max(33, math.ceil(profiles.beat / speed))
  if opts.duration then
    interval = profiles.interval(profile, spec and spec.motion, opts.duration)
  end
  session.handle = motion.loop({
    interval = interval,
    from_start = true,
    on_tick = function(ms)
      if sessions[session.slot] ~= session then
        return false
      end
      if not api.nvim_win_is_valid(session.win) then
        M.close(session.slot)
        return false
      end
      local pose, playing =
        profiles.pose(ms * profiles.beat / interval, profile, spec and spec.motion)
      display(session, pose)
      if not playing and not opts.studio then
        rest(session)
      end
      return playing
    end,
  })
end

--- Preserves an unchanged HUD placement across refreshes and reuses Studio layers.
---@param win integer
---@param file string
---@param anchor table
---@param slot string
---@param opts? table
---@return table
function M.show(win, file, anchor, slot, opts)
  opts = opts or {}
  local portrait = require("yggdrasil.hud.portrait")
  local session = sessions[slot]
  if
    session
    and session.win == win
    and session.sheet.file == file
    and vim.deep_equal(session.anchor, anchor)
    and (not opts.sheet or vim.deep_equal(session.sheet, opts.sheet))
  then
    portrait.show(win, file, anchor, slot)
    if opts.studio then
      play(session, opts)
    end
    return session.sheet
  end
  if session then
    M.close(slot)
  end
  portrait.show(win, file, anchor, slot)
  session = {
    sheet = opts.sheet or assets.inspect(file),
    win = win,
    anchor = vim.deepcopy(anchor),
    slot = slot,
    z = anchor.zindex or 45,
    layers = {},
    current = "neutral",
  }
  sessions[slot] = session
  play(session, opts)
  return session.sheet
end

return M
