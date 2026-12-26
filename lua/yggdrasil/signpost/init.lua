-- The sign every travel shows (fog, door and portal alike): the name of the place you arrive at,
-- between two gold rules on a dark plate, solid where the letters are so it reads over anything.
-- Also keeps the travel's promises: the arrival runs once the screen is covered, the rest once it clears.
local actions = require("yggdrasil.signpost.actions")
local color = require("yggdrasil.motion.actions")
local keys = require("yggdrasil.motion.actions.keys")
local motion = require("yggdrasil.motion")

local M = {}

local skip_ns = vim.api.nvim_create_namespace("yggdrasil_signpost_skip")

-- a breath behind the cover for what the arrival scheduled (the tree, a language server), so the
-- way out never starts on a busy editor and skips its first frames
local SETTLE_MS = 30

-- the travel on screen right now, nil when nobody is on the road
local traveler

M.actions = actions

-- over the banners, the dialogue box and the toasts, so the light covers them instead of being cut
-- by them, and under the title screen and the opening
M.ZINDEX = 255

local function blend_for(alpha)
  return require("yggdrasil.banner.actions").blend_for(alpha)
end

--- Paints the sign's highlight groups for how visible it is right now.
---@param alpha number from 0 (gone) to 1 (fully shown)
---@param solid? boolean the travel hides the page by itself, so the sign never lets it through
function M.paint(alpha, solid)
  local p = require("yggdrasil.themes").palette()
  local plate = color.to_int(p.crust)
  for level = 0, actions.LEVELS do
    vim.api.nvim_set_hl(0, "YggSignPlate" .. level, {
      bg = p.crust,
      blend = solid and 0 or blend_for(alpha * actions.PLATE * level / actions.LEVELS),
    })
  end
  -- letters fade by color, not by blend, so they never ghost the travel behind them
  local letters = solid and 0 or blend_for(math.min(1, alpha * 2))
  vim.api.nvim_set_hl(0, "YggSignName", {
    fg = color.mix(plate, color.to_int(p.text), alpha),
    bg = p.crust,
    blend = letters,
    bold = true,
  })
  vim.api.nvim_set_hl(0, "YggSignRule", {
    fg = color.mix(plate, color.to_int(p.yellow), alpha),
    bg = p.crust,
    blend = letters,
  })
  vim.api.nvim_set_hl(0, "YggSignCaption", {
    fg = color.mix(plate, color.to_int(p.subtext0), alpha),
    bg = p.crust,
    blend = letters,
    italic = true,
  })
end

local function put(buf, ns, row, col, chunks, priority)
  vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
    virt_text = chunks,
    virt_text_win_col = col,
    priority = priority,
  })
end

local function plate_chunks(width)
  local chunks = {}
  for _, run in ipairs(actions.plate_runs(width)) do
    table.insert(chunks, { (" "):rep(run[1]), "YggSignPlate" .. run[2] })
  end
  return chunks
end

--- Draws the sign on a travel's full screen float. Call it after the travel drew its own frame.
---@param state { buf: integer, width: integer, height: integer, name: string|nil, caption: string|nil }
---@param ns integer the travel's namespace, cleared by the travel on every frame
---@param alpha number how visible the sign is
---@param solid? boolean see paint, the plate then stays right around the name
function M.draw(state, ns, alpha, solid)
  if not state.name or state.name == "" or alpha <= 0 then
    return
  end
  local text = actions.text(state.name, state.width)
  local spot = actions.layout(state.width, state.height, vim.fn.strdisplaywidth(text))
  local plate, col = plate_chunks(spot.plate_width), spot.plate_col
  if solid then
    plate, col = { { (" "):rep(spot.rule_width), "YggSignPlate" .. actions.LEVELS } }, spot.rule_col
  end
  for row = spot.top, spot.bottom do
    put(state.buf, ns, row, col, plate, 200)
  end
  local rule_above = actions.rule(spot.rule_width, true)
  put(state.buf, ns, spot.row - 1, spot.rule_col, { { rule_above, "YggSignRule" } }, 210)
  put(state.buf, ns, spot.row, spot.col, { { text, "YggSignName" } }, 210)
  local rule_below = actions.rule(spot.rule_width, false)
  put(state.buf, ns, spot.row + 1, spot.rule_col, { { rule_below, "YggSignRule" } }, 210)
  if state.caption and state.caption ~= "" and spot.row + 2 < state.height then
    local caption, at = actions.caption(state.caption, state.width)
    put(state.buf, ns, spot.row + 2, at, { { caption, "YggSignCaption" } }, 210)
  end
end

--- Runs the travel's arrival once, the moment the screen is covered (or right away without motion).
---@param state { on_covered: fun()|nil, covered: boolean|nil }
function M.arrive(state)
  if state.covered then
    return
  end
  state.covered = true
  if state.on_covered then
    state.on_covered()
  end
end

--- Gives a travel its float back when something closed it: the session of the project you arrive at
--- runs `:only`, which takes every float with it. A float left behind in another tab moves here too.
---@param state table the travel, with its `win`
---@param open_float fun(): table opens the travel's float and returns its window, buffer and size
function M.keep_cover(state, open_float)
  local open = vim.api.nvim_win_is_valid(state.win)
  if open and vim.api.nvim_win_get_tabpage(state.win) == vim.api.nvim_get_current_tabpage() then
    return
  end
  if open then
    vim.api.nvim_win_close(state.win, true)
  end
  local float = open_float()
  state.win, state.buf, state.width, state.height = float.win, float.buf, float.width, float.height
end

local function announce(pattern)
  vim.api.nvim_exec_autocmds("User", { pattern = pattern, modeline = false })
end

--- Whether a travel covers the screen, so whoever has something to say waits for its end
--- (`User YggdrasilTravelOver`).
---@return boolean
function M.traveling()
  return traveler ~= nil and motion.enabled()
end

-- one promise that breaks never keeps the ones after it from being kept
local function try(callback, ...)
  local ok, err = pcall(callback, ...)
  if not ok then
    vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Travel" })
  end
end

--- Arrives if it has not yet and then runs what waits for the screen to clear.
---@param state { on_covered: fun()|nil, on_done: fun()|nil, covered: boolean|nil }
function M.finish(state)
  local traveled = traveler == state
  if traveled then
    traveler = nil
    vim.on_key(nil, skip_ns)
  end
  if not traveled then
    M.arrive(state)
    return state.on_done and state.on_done()
  end
  try(M.arrive, state)
  if state.on_done then
    try(state.on_done)
  end
  announce("YggdrasilTravelOver")
end

--- Ends a travel at once, with everything it promised done.
---@param state table
---@param close fun() gives the screen back
function M.skip(state, close)
  if traveler ~= state then
    return
  end
  if state.tween then
    state.tween:stop()
  end
  state.closed = true
  try(close)
  M.finish(state)
end

-- any key ends this travel, and is swallowed so it never lands in the page underneath. The mouse is
-- swallowed too, but moving it is not a wish to leave
local function listen(state, close)
  vim.on_key(function(_, typed)
    if traveler ~= state then
      vim.on_key(nil, skip_ns)
      return
    end
    if keys.pressed(typed) then
      vim.schedule(function()
        M.skip(state, close)
      end)
    end
    return ""
  end, skip_ns)
end

--- Plays a travel: covers the screen, loads the next place behind the cover with its name in
--- sight, and only then opens, however long the place took. A travel cut short (`state.closed`)
--- stops where it was, and one that cannot draw a frame ends at once, with everything it promised done.
---@param state table the travel, its `tween` is kept here so it can be stopped
---@param opts { ready?: { done: boolean }, duration: integer, covered: number, frame: fun(raw: number), close: fun(), frame_ms?: integer, skippable?: boolean }
function M.play(state, opts)
  local load_at = actions.load_at(opts.covered)
  traveler = state
  if opts.skippable then
    listen(state, opts.close)
  end

  local function give_up()
    M.skip(state, opts.close)
  end

  local function leg(from, to, on_done)
    state.tween = motion.tween({
      duration = math.floor(opts.duration * (to - from)),
      easing = "linear",
      frame_ms = opts.frame_ms or actions.FRAME_MS,
      max_step = actions.MAX_STEP_MS,
      on_frame = function(_, raw)
        opts.frame(from + (to - from) * raw)
      end,
      on_done = on_done,
      on_fail = give_up,
    })
  end

  local function open()
    if state.closed then
      return
    end
    leg(load_at, 1, function()
      try(opts.close)
      M.finish(state)
    end)
  end

  local function covered()
    vim.schedule(function()
      if state.closed then
        return
      end
      -- the covered frame reaches the screen before the load keeps the editor busy
      vim.cmd.redraw()
      try(M.arrive, state)
      -- the load may have closed the cover, and an editor still busy would leave the page in sight
      if not state.closed then
        local drawn, err = pcall(opts.frame, load_at)
        if not drawn then
          vim.notify(tostring(err), vim.log.levels.ERROR, { title = "Travel" })
          return give_up()
        end
        vim.cmd.redraw()
      end
      vim.defer_fn(open, SETTLE_MS)
    end)
  end

  local function start()
    if state.closed then
      return
    end
    if opts.ready and not opts.ready.done then
      return vim.defer_fn(start, 30)
    end
    leg(0, load_at, covered)
  end
  start()
end

return M
