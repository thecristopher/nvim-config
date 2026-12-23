-- Character ornament entrances and panel motion, driven by the shared clock.
local M = {}
local api = vim.api
local actions = require("yggdrasil.chrome.actions.surface")
local ns = api.nvim_create_namespace("YggSurfaceStroke")
local drawings, panels = {}, {}
local watched, fades = {}, {}

local function valid(buf)
  return api.nvim_buf_is_valid(buf) and api.nvim_buf_is_loaded(buf)
end

local function stroke(buf, surface, width, progress)
  if not valid(buf) then
    return
  end
  local text, first, last = actions.stroke(surface, width, progress)
  local chunks = {}
  local cell = 0
  for _, char in ipairs(vim.fn.split(text, "\\zs")) do
    local group = cell >= first and cell < last and "YggSurfaceAccent" or "YggSurfaceQuiet"
    chunks[#chunks + 1] = { char, group }
    cell = cell + vim.fn.strdisplaywidth(char)
  end
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  api.nvim_buf_set_extmark(
    buf,
    ns,
    0,
    0,
    { virt_text = chunks, virt_text_pos = "overlay", priority = 150 }
  )
end

--- Stops a buffer's ornament before its message is replaced or removed.
---@param buf integer
---@param erase? boolean remove the existing ornament highlights too
function M.clear(buf, erase)
  local drawing = drawings[buf]
  drawings[buf] = nil
  if drawing and drawing.handle then
    drawing.handle:stop()
  end
  if erase and valid(buf) then
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  end
end

--- Animates only the ornament, keeping the message readable from the first frame.
---@param buf integer
---@param surface table
---@param width integer
function M.decorate(buf, surface, width)
  M.clear(buf)
  local drawing = { surface = surface, width = width }
  drawings[buf] = drawing
  drawing.handle = require("yggdrasil.motion").tween({
    duration = surface.enter_ms or 350,
    easing = "in_out_sine",
    on_frame = function(t)
      if drawings[buf] == drawing then
        stroke(buf, surface, width, t)
      end
    end,
    on_done = function()
      if drawings[buf] == drawing then
        drawings[buf] = nil
      end
    end,
  })
  if not watched[buf] then
    watched[buf] = true
    api.nvim_create_autocmd("BufWipeout", {
      buffer = buf,
      once = true,
      callback = function()
        M.clear(buf)
        watched[buf] = nil
      end,
    })
  end
end

--- Cancels a panel entrance before a resize or close changes its destination.
---@param win integer
function M.stop(win)
  local panel = panels[win]
  panels[win] = nil
  if panel and panel.handle then
    panel.handle:stop()
  end
end

--- Opens a panel through its character's geometry and restores its exact resting bounds.
---@param win integer
function M.enter(win)
  M.stop(win)
  local surface = require("yggdrasil.skin").presentation().surface
  if not surface or vim.g.yggdrasil_character_ui == false then
    return
  end
  local config = api.nvim_win_get_config(win)
  local target = {
    relative = config.relative,
    row = config.row,
    col = config.col,
    width = config.width,
    height = config.height,
  }
  local panel = { buf = api.nvim_win_get_buf(win), target = target }
  panels[win] = panel
  panel.handle = require("yggdrasil.motion").tween({
    duration = surface.enter_ms or 350,
    easing = "out_cubic",
    on_frame = function(t)
      if
        panels[win] == panel
        and api.nvim_win_is_valid(win)
        and api.nvim_win_get_buf(win) == panel.buf
      then
        api.nvim_win_set_config(
          win,
          actions.entrance(target, surface, t, vim.o.columns, vim.o.lines)
        )
      end
    end,
    on_done = function()
      if panels[win] == panel then
        panels[win] = nil
      end
    end,
  })
end

local function finish(win)
  local fade = fades[win]
  if not fade then
    return
  end
  fades[win] = nil
  if fade.handle then
    fade.handle:stop()
  end
  if api.nvim_win_is_valid(win) then
    vim.wo[win].winblend = fade.rest
  end
end

--- Bring an already readable picker into focus without moving its cursor or changing its size.
---@param win integer
function M.focus(win)
  if not win or not api.nvim_win_is_valid(win) then
    return
  end
  finish(win)
  local motion = require("yggdrasil.motion")
  if not motion.enabled() or vim.g.yggdrasil_character_ui == false then
    return
  end
  local fade = { rest = vim.wo[win].winblend }
  fades[win] = fade
  fade.handle = motion.tween({
    duration = 120,
    on_frame = function(t)
      if fades[win] == fade and api.nvim_win_is_valid(win) then
        vim.wo[win].winblend = math.min(100, fade.rest + math.floor(14 * (1 - t)))
      end
    end,
    on_done = function()
      fades[win] = nil
    end,
  })
end

--- Settles active ornaments and panels when motion is disabled.
function M.settle()
  for win in pairs(fades) do
    finish(win)
  end
  for buf, drawing in pairs(drawings) do
    stroke(buf, drawing.surface, drawing.width, 1)
    M.clear(buf)
  end
  for win, panel in pairs(panels) do
    if api.nvim_win_is_valid(win) and api.nvim_win_get_buf(win) == panel.buf then
      api.nvim_win_set_config(win, panel.target)
    end
    M.stop(win)
  end
end

--- Hooks surface cleanup into the chrome lifecycle.
---@param group integer
function M.setup(group)
  api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(ev)
      local win = tonumber(ev.match)
      if win then
        finish(win)
        M.stop(win)
      end
    end,
  })
  api.nvim_create_autocmd(
    "User",
    { group = group, pattern = "YggdrasilMotion", callback = M.settle }
  )
end

return M
