-- The way between worlds: light closes over the editor, the next place is announced inside it and it
-- opens on the project you arrive at. Each world crosses its own way: Shar's moon, the grace, a
-- stepping disc, a portal or a wall of fire. A float over the editor like the fog wall and the
-- door, where only the light is solid.
local actions = require("yggdrasil.portal.actions")
local motion = require("yggdrasil.motion")
local signpost = require("yggdrasil.signpost")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_portal")
local current

local function paint_groups(kind)
  local p = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  for shade = 1, actions.SHADES do
    local light = blend(p[kind.color], p.crust, (shade - 1) / (actions.SHADES - 1))
    vim.api.nvim_set_hl(0, "YggPortalRing" .. shade, { bg = light, blend = 0 })
    local mote = p[kind.mote or kind.color]
    vim.api.nvim_set_hl(0, "YggPortalMote" .. shade, { fg = mote, bg = light, blend = 0 })
  end
  vim.api.nvim_set_hl(0, "YggPortalGap", { bg = p.base, blend = 100 })
end

local function close(state)
  if not state then
    return
  end
  state.closed = true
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
    zindex = signpost.ZINDEX,
    noautocmd = true,
  })
  -- a blended window lets each group choose: the opening stays clear, the light stays solid
  vim.wo[win].winblend = 1
  vim.wo[win].winhighlight = "Normal:YggPortalGap"
  return { buf = buf, win = win, width = width, height = height }
end

local function put(state, row, col, chunks)
  if #chunks > 0 then
    vim.api.nvim_buf_set_extmark(state.buf, ns, row, 0, {
      virt_text = chunks,
      virt_text_win_col = col,
      priority = 100,
    })
  end
end

-- only the light is drawn: the opening is left to the window, so the page reads through it
local function draw(state, raw)
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  local runs_of = actions.frame(state.kind, state.width, state.height, raw)
  for row = 0, state.height - 1 do
    local col, from, chunks = 0, 0, {}
    for _, run in ipairs(runs_of(row)) do
      if run[2] == 0 then
        put(state, row, from, chunks)
        chunks, from = {}, col + run[1]
      else
        local group = (run[3] and "YggPortalMote" or "YggPortalRing") .. run[2]
        chunks[#chunks + 1] = { run[3] or (" "):rep(run[1]), group }
      end
      col = col + run[1]
    end
    put(state, row, from, chunks)
  end
end

--- Closes the light over the editor, announces the next place inside it and opens again, unless
--- animations are stilled (then both callbacks run at once).
---@param name string|nil where you are going, like a project or a branch
---@param opts? TravelOpts
function M.open(name, opts)
  opts = opts or {}
  local state = {
    name = name,
    caption = opts.caption,
    on_covered = opts.on_covered,
    on_done = opts.on_done,
  }
  if not motion.enabled() or vim.g.yggdrasil_fog == false then
    return signpost.finish(state)
  end
  close(current)
  state.kind = actions.kind(opts.effect or require("yggdrasil.franchise.universe").current().travel)
  require("yggdrasil.sound").play(opts.sound or state.kind.sound or "portal")
  state = vim.tbl_extend("force", open_float(), state)
  current = state
  paint_groups(state.kind)
  signpost.play(state, {
    duration = opts.duration or actions.DURATION,
    covered = actions.COVERED,
    skippable = opts.skippable,
    frame = function(raw)
      signpost.keep_cover(state, open_float)
      draw(state, raw)
      local sign = signpost.actions.alpha(raw, actions.SIGN.from, actions.SIGN.to)
      signpost.paint(sign, true)
      signpost.draw(state, ns, sign, true)
    end,
    close = function()
      close(state)
      current = current ~= state and current or nil
    end,
  })
end

return M
