-- Runes: the statusline's tally of work done. Saving earns them, felling enemies earns more,
-- and dying drops them as a bloodstain you can only reclaim by winning the next fight.
local ease = require("yggdrasil.motion.actions")

local M = {}

M.RUNES_PER_EDIT = 25

-- banner kinds that pay out, and the one that costs you everything
M.BOUNTIES = { felled = 800, great = 5000, cleansed = 300, grace = 150 }

function M.format(amount)
  local digits = tostring(math.floor(amount))
  local grouped = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (grouped:gsub("^,", ""))
end

function M.gain_for_edits(edits)
  return math.max(0, edits or 0) * M.RUNES_PER_EDIT
end

-- the counter spins up like the game's instead of jumping straight to the total
function M.roll(from, to, t)
  return math.floor(from + (to - from) * ease.ease("out_cubic", t) + 0.5)
end

function M.award(state, amount)
  return { held = state.held + amount, bloodstain = state.bloodstain }
end

--- Takes runes out of the purse for something bought, never below zero.
---@param state { held: integer, bloodstain: integer }
---@param amount integer
---@return { held: integer, bloodstain: integer }
function M.spend(state, amount)
  return { held = math.max(0, state.held - math.max(0, amount)), bloodstain = state.bloodstain }
end

-- an older bloodstain is gone for good once you die again, just like the Lands Between
function M.die(state)
  return { held = 0, bloodstain = state.held }
end

function M.recover(state)
  return { held = state.held + state.bloodstain, bloodstain = 0 }
end

-- what a banner does to your runes: death drops them, victory reclaims the stain and pays out
function M.after_banner(state, kind)
  if kind == "died" then
    return M.die(state)
  end
  local bounty = M.BOUNTIES[kind]
  if not bounty then
    return state
  end
  return M.award(M.recover(state), bounty)
end

M.MERCHANT_EVERY = 10000

--- Tells whether a gain crossed into a new multiple of step, the moment the merchant shows up.
---@param before integer tally before the gain
---@param after integer tally after it
---@param step integer|nil M.MERCHANT_EVERY by default
---@return boolean
function M.crossed(before, after, step)
  step = step or M.MERCHANT_EVERY
  return math.floor(after / step) > math.floor(before / step)
end

--- Tells whether the merchant shows up for a change of the tally: a new milestone, unless the
--- caller keeps him away.
---@param before integer tally before the change
---@param after integer tally after it
---@param merchant boolean|nil false keeps the merchant away
---@return boolean
function M.merchant_due(before, after, merchant)
  return merchant ~= false and M.crossed(before, after)
end

--- The tally in the old state file, "held bloodstain".
---@param text string|nil
---@return { held: integer, bloodstain: integer }
function M.decode(text)
  local held, bloodstain = (text or ""):match("^(%d+)%s+(%d+)$")
  return { held = tonumber(held) or 0, bloodstain = tonumber(bloodstain) or 0 }
end

--- The tally as stored, from the old file while the new one holds nothing yet.
---@param stored table what the JSON file holds
---@param old fun(): string|nil the old file's text
---@return { held: integer, bloodstain: integer }
function M.tally(stored, old)
  if type(stored.held) ~= "number" then
    return M.decode(old())
  end
  return { held = stored.held, bloodstain = stored.bloodstain or 0 }
end

return M
