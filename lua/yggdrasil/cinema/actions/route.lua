local M = {}
local names = { "PROJECT", "COMMIT", "PULL REQUEST" }

--- One bright point travels to the current action. The other stops are navigation, not completion.
---@param step integer
---@param width integer
---@param t number
---@return table
function M.frame(step, width, t)
  local span = math.min(30, math.floor(width / 3))
  local first = math.floor(width / 2) - span
  local target = first + (step - 1) * span
  local start = math.max(1, first - 12, target - span)
  local eased = require("yggdrasil.motion.actions").ease("in_out_sine", math.min(1, t / 0.48))
  local light = start + math.floor((target - start) * eased + 0.5)
  local fade = math.min(1, t / 0.15, (1 - t) / 0.22)
  local stops = {}
  for i, name in ipairs(names) do
    local col = first + (i - 1) * span
    stops[i] = { label = name, col = col, left = col - math.floor(#name / 2) }
  end
  return {
    light = light,
    stops = stops,
    tail = math.floor(10 * math.sin(math.pi * eased)),
    blend = math.floor(100 * (1 - fade)),
  }
end

--- Keep both ends of a branch comparison visible in narrow windows.
---@param branch string
---@param base? string
---@param width integer
---@return string
function M.caption(branch, base, width)
  local fit = require("yggdrasil.ui.text").fit
  if not base then
    return fit(branch, width)
  end
  local right = fit(base, math.floor((width - 3) / 2))
  return fit(branch, width - 3 - vim.fn.strdisplaywidth(right)) .. " → " .. right
end

return M
