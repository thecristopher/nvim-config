-- The statusline's mode badge: named the franchise's way, and fading into the next mode's color
-- instead of cutting to it.
local actions = require("core.chrome.actions")

local M = {}

-- how long a new mode's name takes to turn over on the badge
local REVEAL_MS = 150
-- how far the name has turned over, nil once it shows whole
local revealed = nil

---The mode's name in the franchise in use, for lualine's mode component.
---@return string
function M.label()
  local label =
    actions.mode_label(vim.api.nvim_get_mode().mode, require("core.franchise").current().chrome)
  return revealed and actions.reveal(label, revealed) or label
end

-- the new name types itself onto the badge, letter by letter, on core/motion's clock
local function turn_over()
  local motion = require("core.motion")
  if not motion.enabled() then
    return
  end
  local utils = require("core.utils")
  motion.tween({
    duration = REVEAL_MS,
    easing = "out_cubic",
    on_frame = function(t)
      revealed = t < 1 and t or nil
      utils.refresh_statusline()
    end,
    on_done = function()
      revealed = nil
      utils.refresh_statusline()
    end,
  })
end

local function theme()
  return require("core.themes.actions").lualine_theme(require("core.themes").palette())
end

-- the badge and the separator glued to it, lualine creates the separator the first time it draws
local function badge_groups(mode)
  local groups = { ["lualine_a_" .. mode] = "bg" }
  local prefix = "lualine_transitional_lualine_a_" .. mode .. "_to_"
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    if name:sub(1, #prefix) == prefix then
      groups[name] = "fg"
    end
  end
  return groups
end

local function fade(from, to)
  local colors = theme()
  if not (colors[from] and colors[to]) or from == to then
    return
  end
  local motion = require("core.motion")
  for name, side in pairs(badge_groups(to)) do
    local target = vim.api.nvim_get_hl(0, { name = name, link = false })
    target[side] = colors[to].a.bg
    local start = vim.deepcopy(target)
    start[side] = colors[from].a.bg
    vim.api.nvim_set_hl(0, name, start)
    motion.fade_hl(name, target, { duration = 220 })
  end
end

function M.setup(group)
  local last = "normal"
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = group,
    callback = function()
      local now = actions.mode_name(vim.v.event.new_mode)
      if now ~= last then
        turn_over()
      end
      fade(last, now)
      last = now
    end,
  })
end

return M
