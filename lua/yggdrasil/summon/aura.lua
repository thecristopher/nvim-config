-- The aura of Claude's panel: the border beside it and the crown's phase wear a color for what
-- Claude is doing, moving on yggdrasil/motion's clock while it thinks, waits or compacts and still
-- otherwise. With motion stilled every phase shows its settled color.
local actions = require("yggdrasil.summon.actions.aura")

local M = {}

local loop = nil
local since = 0

local function paint(phase, elapsed)
  local p = require("yggdrasil.themes").palette()
  local mechanic = require("yggdrasil.franchise").mechanic("aura")
  local color = actions.color(mechanic, phase, p, elapsed)
  vim.api.nvim_set_hl(0, "YggSummonAura", { fg = color, bg = p.base })
  vim.api.nvim_set_hl(0, "YggCrownPhase", { fg = color, bg = p.mantle, bold = true })
end

local function stop()
  if loop then
    loop:stop()
    loop = nil
  end
end

--- Paints the aura for the state Claude is in, starting or stopping its motion.
---@param before table the state before the event
---@param after table the state after it
function M.update(before, after)
  local phase = after.phase
  if before.phase ~= phase or not loop then
    since = vim.uv.now()
  end
  stop()
  local motion = require("yggdrasil.motion")
  local mechanic = require("yggdrasil.franchise").mechanic("aura")
  if not motion.enabled() or not actions.moves(mechanic, phase) then
    return paint(phase, nil)
  end
  loop = motion.loop({
    interval = 80,
    on_tick = function()
      if require("yggdrasil.summon").state().phase ~= phase then
        return false
      end
      paint(phase, vim.uv.now() - since)
      require("yggdrasil.summon.crown").refresh()
    end,
  })
end

return M
