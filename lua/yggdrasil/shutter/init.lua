-- The camera's shutter: the iris closes over the editor from the edges, turning as its six blades
-- meet, the next set is announced on them, and they open again on the project you arrive at with the
-- flash going off. A float over the editor like the fog wall, the door and the curtain, where only
-- the blades are solid and the opening is clear.
local actions = require("yggdrasil.shutter.actions")
local disc = require("yggdrasil.shutter.actions.disc")
local motion = require("yggdrasil.motion")
local signpost = require("yggdrasil.signpost")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_shutter")
local current

-- the blades are dark metal whose edges catch the region's accent, so every role brings its own
-- glint
local function paint_groups(effect)
  local p = require("yggdrasil.themes").palette()
  local blend = require("yggdrasil.themes.actions").blend
  local lit = effect == "portal" and "#ffa343"
    or effect == "eclipse" and "#c9a6ff"
    or blend(p.yellow, p.surface2, 0.45)
  for shade = 1, actions.SHADES do
    local fg = blend(lit, p.crust, (shade - 1) / (actions.SHADES - 1))
    vim.api.nvim_set_hl(0, "YggShutterBlade" .. shade, { fg = fg, bg = p.crust })
  end
end

-- the opening stays clear, except while the flash whitens it
local function paint_flash(strength)
  local p = require("yggdrasil.themes").palette()
  vim.api.nvim_set_hl(0, "YggShutterGap", {
    bg = p.text,
    blend = math.floor(100 - strength * 100 + 0.5),
  })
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
  -- a blended window lets each group choose: the opening stays clear, the blades stay solid
  vim.wo[win].winblend = 1
  vim.wo[win].winhighlight = "Normal:YggShutterGap"
  return { buf = buf, win = win, width = width, height = height }
end

local function chunks(runs)
  local row = {}
  for _, run in ipairs(runs) do
    if run[2] == 0 then
      table.insert(row, { (" "):rep(run[1]), "YggShutterGap" })
    else
      table.insert(row, { ("█"):rep(run[1]), "YggShutterBlade" .. run[2] })
    end
  end
  return row
end

local function draw(state, raw)
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  local cover = actions.cover(raw)
  local apothem = actions.apothem(state.width, state.height, cover)
  local normals = actions.normals(actions.turn(cover))
  for row = 0, state.height - 1 do
    vim.api.nvim_buf_set_extmark(state.buf, ns, row, 0, {
      virt_text = chunks(
        state.disc and disc.row(state.disc, state.width, state.height, row, cover, raw)
          or actions.row(state.width, state.height, row, apothem, normals)
      ),
      virt_text_win_col = 0,
      priority = 100,
    })
  end
end

--- Closes the shutter over the editor, announces the next set on its blades and opens again with
--- the flash, unless animations are stilled (then both callbacks run at once).
---@param name string|nil the set being announced, like the project or branch you travel to
---@param opts? TravelOpts
function M.open(name, opts)
  opts = opts or {}
  local state = { name = name, on_covered = opts.on_covered, on_done = opts.on_done }
  if not motion.enabled() or vim.g.yggdrasil_fog == false then
    return signpost.finish(state)
  end
  close(current)
  if opts.effect == "portal" or opts.effect == "eclipse" then
    state.disc = opts.effect
  end
  require("yggdrasil.sound").play(state.disc and "fog" or "shutter")
  state = vim.tbl_extend("force", open_float(), state)
  current = state
  paint_groups(state.disc)
  paint_flash(0)
  state.tween = motion.tween({
    duration = state.disc and 500 or actions.DURATION,
    easing = "linear",
    frame_ms = 40,
    on_frame = function(_, raw)
      if not vim.api.nvim_win_is_valid(state.win) then
        return
      end
      paint_flash(state.disc and 0 or actions.flash(raw))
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
