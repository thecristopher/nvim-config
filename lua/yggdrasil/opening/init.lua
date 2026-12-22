-- The opening: once a day the World Tree grows out of the ground in the region's colors, the thread
-- climbs it, the worlds light up and the name rises over the water. All of it is text, so it plays
-- in any terminal with room for it, and yggdrasil/title greets the day where it cannot.
-- :Opening plays it on demand, vim.g.yggdrasil_opening = false keeps the title screen.
local actions = require("yggdrasil.opening.actions")
local tree = require("yggdrasil.opening.tree")
local motion = require("yggdrasil.motion")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_opening")
local tree_ns = vim.api.nvim_create_namespace("yggdrasil_opening_tree")
-- every frame colors thousands of cells, and leaves need no more than this
local FRAME_MS = 66

local scene
local starting = false

local function words_at(elapsed)
  local alpha = actions.words_alpha(elapsed)
  if alpha == 0 then
    return nil
  end
  local p = require("yggdrasil.themes").palette()
  return {
    { row = scene.tree.words_row, text = scene.words, fg = p.text, alpha = alpha },
    { row = scene.tree.lines - 1, text = "press any key", fg = p.subtext0, alpha = alpha * 0.8 },
  }
end

local function draw(elapsed)
  if not vim.api.nvim_win_is_valid(scene.win) or actions.over(elapsed) then
    return M.close()
  end
  scene.tree.words = words_at(elapsed)
  tree.draw(scene.buf, tree_ns, scene.tree, elapsed)
end

local function clear_page(buf, columns, lines)
  local rows = {}
  for row = 1, lines do
    rows[row] = (" "):rep(columns)
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, rows)
end

local function open_window(columns, lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  clear_page(buf, columns, lines)
  vim.api.nvim_set_hl(0, "YggOpeningNight", { bg = require("yggdrasil.themes").palette().crust })
  local win = vim.api.nvim_open_win(buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = columns,
    height = lines,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 260,
    noautocmd = true,
  })
  -- floats inherit the global winblend, and any blend lets the screen underneath show through
  vim.wo[win].winblend = 0
  vim.wo[win].winhighlight = "Normal:YggOpeningNight"
  return buf, win
end

local function open(planted)
  local buf, win = open_window(planted.columns, planted.lines)
  scene = { buf = buf, win = win, tree = planted, words = tree.caption() }
  scene.sound = require("yggdrasil.title").start_music()
  scene.loop = motion.loop({ interval = FRAME_MS, from_start = true, on_tick = draw })
end

--- Ends the opening and gives the screen back.
---@return false so the loop that drew it stops
function M.close()
  local old = scene
  scene = nil
  if old then
    if old.loop then
      old.loop:stop()
    end
    if old.sound then
      pcall(old.sound.kill, old.sound, 15)
    end
    pcall(vim.api.nvim_win_close, old.win, true)
    pcall(vim.api.nvim_buf_delete, old.buf, { force = true })
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilOpeningOver", modeline = false })
  end
  return false
end

--- Whether the opening covers the screen, or is about to.
---@return boolean
function M.playing()
  return scene ~= nil or starting
end

-- what keeps it from playing on this screen
local function blocked()
  return actions.blocked({
    enabled = vim.g.yggdrasil_opening ~= false,
    motion = motion.enabled(),
    columns = vim.o.columns,
    lines = vim.o.lines,
  })
end

-- a terminal often settles its size right after it opens, so the tree fits the new one and goes on
local function refit()
  if not scene then
    return
  end
  if blocked() then
    return M.close()
  end
  scene.tree = tree.replant(scene.tree)
  local columns, lines = scene.tree.columns, scene.tree.lines
  vim.api.nvim_buf_clear_namespace(scene.buf, -1, 0, -1)
  clear_page(scene.buf, columns, lines)
  vim.api.nvim_win_set_config(scene.win, { width = columns, height = lines })
end

--- Plays the opening, or hands over to the fallback with the reason it cannot play here.
---@param fallback fun(reason: string)
function M.play(fallback)
  if scene or starting then
    return
  end
  local reason = blocked()
  if reason then
    return fallback(reason)
  end
  starting = true
  tree.plant(function(planted)
    starting = false
    open(planted)
  end)
end

function M.setup()
  vim.on_key(function()
    if scene then
      vim.schedule(M.close)
      return ""
    end
  end, ns)
  local group = vim.api.nvim_create_augroup("yggdrasil_opening", { clear = true })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = refit })
  vim.api.nvim_create_user_command("Opening", function()
    M.play(function(reason)
      vim.notify("No opening here: " .. reason, vim.log.levels.WARN, { title = "Opening" })
    end)
  end, { desc = "Play the World Tree opening" })
end

return M
