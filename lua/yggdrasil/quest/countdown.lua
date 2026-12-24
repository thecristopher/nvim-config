-- The seconds before a step takes itself. Any key you type stops them and leaves the step on offer.
local M = {}

-- mouse moves and focus changes come in as keys too, and nobody means them as an answer
local function meant(key)
  return key ~= "" and key:sub(1, 2) ~= "\128\253"
end

--- Starts a countdown.
---@param id string one listener per id, so one out of sight never takes the keys of the one you see
---@param delay integer milliseconds
---@param on { tick: fun(left: integer), done: fun(), kept: fun(), hears?: fun(key: string): boolean }
---@return fun() stop
function M.start(id, delay, on)
  local left = math.max(1, math.floor(delay / 1000 + 0.5))
  local pause = math.floor(delay / left)
  local typed = vim.api.nvim_create_namespace("yggdrasil_quest_countdown_" .. id)
  local over = false
  local function stop()
    if not over then
      over = true
      vim.on_key(nil, typed)
    end
  end
  vim.on_key(function(_, key)
    if meant(key or "") and (not on.hears or on.hears(key)) then
      stop()
      vim.schedule(on.kept)
    end
  end, typed)
  local function tick()
    if over then
      return
    end
    if left == 0 then
      stop()
      return on.done()
    end
    on.tick(left)
    left = left - 1
    vim.defer_fn(tick, pause)
  end
  tick()
  return stop
end

return M
