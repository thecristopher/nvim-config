-- The way between worlds: rings of light close over the editor, the next place is announced inside
-- them and they open on the project you arrive at. Each world crosses its own way, a portal, an
-- eclipse, a stepping disc or a wall of fire. A float over the editor like the fog wall and the
-- door, where only the light is solid.
local actions = require("yggdrasil.portal.actions")
local motion = require("yggdrasil.motion")
local signpost = require("yggdrasil.signpost")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_portal")
-- crossing to a project happens many times a day, so it is quicker than the other moments
local PROJECT_MS = 500
local current

local function paint_groups(kind)
  local p = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  for shade = 1, actions.SHADES do
    local light = blend(p[kind.color], p.crust, (shade - 1) / (actions.SHADES - 1))
    vim.api.nvim_set_hl(0, "YggPortalRing" .. shade, { bg = light, blend = 0 })
  end
  vim.api.nvim_set_hl(0, "YggPortalGap", { bg = p.base, blend = 100 })
end

local function close(state)
  if not state then
    return
  end
  if state.tween then
    state.tween:stop()
  end
  -- a travel cut short by the next one still arrives, so no project is left half loaded
  signpost.arrive(state)
  pcall(vim.api.nvim_win_close, state.win, true)
  pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
end

local function open_float()
  local width, height = vim.o.columns, vim.o.lines - 1
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local blank = (" "):rep(width)
  local lines = {}
  for row = 1, height do
    lines[row] = blank
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)

  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = width,
    height = height,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 200,
    noautocmd = true,
  })
  -- a blended window lets each group choose: the opening stays clear, the light stays solid
  vim.wo[win].winblend = 1
  vim.wo[win].winhighlight = "Normal:YggPortalGap"
  return { buf = buf, win = win, width = width, height = height }
end

-- only the light is drawn: the opening is left to the window, so the page reads through it
local function draw(state, raw)
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  for row = 0, state.height - 1 do
    local col = 0
    for _, run in ipairs(actions.row(state.kind, state.width, state.height, row, raw)) do
      if run[2] > 0 then
        vim.api.nvim_buf_set_extmark(state.buf, ns, row, 0, {
          virt_text = { { (" "):rep(run[1]), "YggPortalRing" .. run[2] } },
          virt_text_win_col = col,
          priority = 100,
        })
      end
      col = col + run[1]
    end
  end
end

--- Closes the light over the editor, announces the next place inside it and opens again, unless
--- animations are stilled (then both callbacks run at once).
---@param name string|nil where you are going, like a project or a branch
---@param opts? TravelOpts
function M.open(name, opts)
  opts = opts or {}
  local state = { name = name, on_covered = opts.on_covered, on_done = opts.on_done }
  if not motion.enabled() or vim.g.yggdrasil_fog == false then
    return signpost.finish(state)
  end
  close(current)
  state.kind = actions.kind(opts.effect or require("yggdrasil.franchise.universe").current().travel)
  require("yggdrasil.sound").play("portal")
  state = vim.tbl_extend("force", open_float(), state)
  current = state
  paint_groups(state.kind)
  state.tween = motion.tween({
    duration = opts.effect and PROJECT_MS or actions.DURATION,
    easing = "linear",
    frame_ms = 40,
    on_frame = function(_, raw)
      if not vim.api.nvim_win_is_valid(state.win) then
        return
      end
      draw(state, raw)
      local sign = signpost.actions.alpha(raw, actions.SIGN.from, actions.SIGN.to)
      signpost.paint(sign)
      signpost.draw(state, ns, sign)
      if raw >= actions.COVERED and not state.covered then
        vim.schedule(function()
          signpost.arrive(state)
        end)
      end
    end,
    on_done = function()
      close(state)
      if current == state then
        current = nil
      end
      signpost.finish(state)
    end,
  })
end

return M
