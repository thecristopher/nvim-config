--- Drives both Studio previews from the same position in a sequence of holds.
local M = {}
local profiles = require("yggdrasil.voice.motion.profiles")

local function paint(t)
  local frame = t.frames[t.index]
  t.render(frame.pose, t.index, #t.frames, math.floor(frame.ms / t.speed + 0.5))
end

local function seek(t, ms)
  t.position = ms % t.length
  for i, frame in ipairs(t.frames) do
    if t.position < frame.start + frame.ms then
      if t.index ~= i then
        t.index = i
        paint(t)
      end
      return
    end
  end
end

--- Releases the current clock and rejects callbacks from earlier selections.
---@param t table
function M.stop(t)
  if t.handle then
    t.handle:stop()
    t.handle = nil
  end
end

local function run(t)
  M.stop(t)
  paint(t)
  if t.paused or (not t.animated and not t.finish) then
    return
  end
  local start = t.position
  local handle
  handle = require("yggdrasil.motion").loop({
    from_start = true,
    interval = math.max(33, math.floor(t.interval / t.speed)),
    on_tick = function(elapsed)
      if t.handle ~= handle then
        return false
      end
      local ms = start + elapsed * t.speed
      if t.finish and ms >= t.length then
        M.stop(t)
        t.finish()
        return false
      end
      seek(t, ms)
      return true
    end,
  })
  t.handle = handle
end

--- Starts a repeating study or a timed editor reaction.
---@param t table
---@param face string
---@param timing? table
---@param animated boolean
---@param finish? fun()
function M.start(t, face, timing, animated, finish)
  local duration = require("yggdrasil.voice.editor_avatar").duration
  t.interval = finish and profiles.interval(face, timing, duration) or profiles.beat
  t.animated, t.finish = animated, finish
  t.frames = animated and profiles.timeline(face, timing, t.interval)
    or { { pose = "neutral", ms = duration } }
  t.length = 0
  for _, frame in ipairs(t.frames) do
    frame.start = t.length
    t.length = t.length + frame.ms
  end
  if finish then
    while t.frames[#t.frames].start >= duration do
      table.remove(t.frames)
    end
    local last = t.frames[#t.frames]
    last.ms = duration - last.start
    t.length = duration
  end
  t.position, t.index = 0, 1
  run(t)
end

--- Pauses at the current hold or resumes at the selected speed.
---@param t table
---@param speed? number
function M.toggle(t, speed)
  if speed then
    t.speed = speed
  else
    t.paused = not t.paused
  end
  run(t)
end

--- Pauses and moves by one visible hold, wrapping at either end.
---@param t table
---@param delta integer
function M.step(t, delta)
  t.paused = true
  t.index = (t.index - 1 + delta) % #t.frames + 1
  t.position = t.frames[t.index].start
  run(t)
end

return M
