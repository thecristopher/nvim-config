-- Use the editor clock instead of playback position so seeking adds no listening time.
local M = {}
local MAX_GAP = 9000
local BATCH_MS = 60000

local function same_session(a, b)
  if not a or not b then
    return false
  end
  local gap = b.at - a.at
  return gap >= 0
    and gap <= MAX_GAP
    and a.month == b.month
    and a.id == b.id
    and a.source == b.source
end

--- Batch confirmed intervals by song and keep a running session across track changes.
---@param write fun(batch: table)
---@return table
function M.new(write)
  local previous, pending
  local duration = 0
  local clock = {}

  --- Save accumulated time without breaking the session.
  function clock.flush()
    if pending then
      local batch = pending
      pending = nil
      write(batch)
    end
  end

  local function accrue(sample, delta)
    if delta == 0 then
      return
    end
    if not pending then
      pending = {
        id = sample.id,
        month = sample.month,
        track = sample.track,
        ms = 0,
        night = 0,
        sessions = duration == 0 and 1 or 0,
      }
    end
    duration = duration + delta
    pending.longest = duration
    pending.ms = pending.ms + delta
    if sample.hour < 6 or sample.hour >= 22 then
      pending.night = pending.night + delta
    end
  end

  --- Receive a playing snapshot, or nil when playback or focus ends.
  ---@param sample? table
  function clock.observe(sample)
    if sample and previous and same_session(previous, sample) then
      accrue(previous, sample.at - previous.at)
      if previous.key ~= sample.key or (pending and pending.ms >= BATCH_MS) then
        clock.flush()
      end
    else
      clock.flush()
      duration = 0
    end
    previous = sample
  end
  return clock
end
return M
