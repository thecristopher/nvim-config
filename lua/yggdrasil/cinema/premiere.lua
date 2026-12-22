-- The scene of a new PR: its world grows over the editor with the PR's name on the water, then
-- gives the screen back. The world is the opening's own, drawn by yggdrasil/opening/tree.lua.
local actions = require("yggdrasil.cinema.actions.sendoff")
local signpost = require("yggdrasil.signpost")
local tree = require("yggdrasil.opening.tree")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_premiere")

local function clear_page(buf, width, height)
  local rows = {}
  for row = 1, height do
    rows[row] = (" "):rep(width)
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, rows)
end

local function open_float()
  local width, height = vim.o.columns, vim.o.lines
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  clear_page(buf, width, height)
  vim.api.nvim_set_hl(0, "YggPremiereNight", { bg = tree.night() })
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
  vim.wo[win].winblend = 100
  vim.wo[win].winhighlight = "Normal:YggPremiereNight"
  return { buf = buf, win = win, width = width, height = height }
end

-- the world planted again when the terminal changed size, on a page that fits it
local function refit(state)
  if state.width == vim.o.columns and state.height == vim.o.lines then
    return
  end
  state.tree = tree.replant(state.tree)
  state.width, state.height = state.tree.columns, state.tree.lines
  vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
  clear_page(state.buf, state.width, state.height)
  vim.api.nvim_win_set_config(state.win, { width = state.width, height = state.height })
end

local function draw(state, elapsed)
  local buf = state.buf
  signpost.keep_cover(state, open_float)
  if state.buf ~= buf then
    -- a new page has none of the rows drawn before
    state.tree.drawn = {}
  end
  refit(state)
  local p = require("yggdrasil.themes").palette()
  state.tree.held = { leave = actions.beat("leave", elapsed) }
  state.tree.words =
    actions.words(state.tree, elapsed, state.text, { title = p.text, caption = p.subtext0 })
  vim.wo[state.win].winblend = actions.blend(elapsed)
  tree.draw(state.buf, ns, state.tree, elapsed)
end

local function close(state)
  pcall(vim.api.nvim_win_close, state.win, true)
  pcall(vim.api.nvim_buf_delete, state.buf, { force = true })
end

--- Plays the scene with a world already planted.
---@param planted table from yggdrasil.opening.tree
---@param opts { title: string, caption: string, on_covered: fun(), on_done: fun() }
function M.play(planted, opts)
  local state = vim.tbl_extend("force", open_float(), {
    tree = planted,
    text = { title = opts.title, caption = opts.caption },
    on_covered = opts.on_covered,
    on_done = opts.on_done,
  })
  signpost.play(state, {
    duration = actions.DURATION,
    covered = actions.COVERED,
    frame_ms = actions.FRAME_MS,
    skippable = true,
    frame = function(raw)
      draw(state, raw * actions.DURATION)
    end,
    close = function()
      close(state)
    end,
  })
end

return M
