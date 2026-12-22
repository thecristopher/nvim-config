-- The opening: once a day the World Tree grows out of the ground in the region's colors, the thread
-- climbs it, the worlds light up and the name rises over the water. All of it is text, so it plays
-- in any terminal with room for it, and yggdrasil/title greets the day where it cannot.
-- :Opening plays it on demand, vim.g.yggdrasil_opening = false keeps the title screen.
local actions = require("yggdrasil.opening.actions")
local tree = require("yggdrasil.opening.tree")
local motion = require("yggdrasil.motion")
local color = require("yggdrasil.motion.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_opening")
local tree_ns = vim.api.nvim_create_namespace("yggdrasil_opening_tree")
-- every frame colors thousands of cells, and leaves need no more than this
local FRAME_MS = 66

local scene
local starting = false

local function centered(row, text, group)
  local col = math.floor((scene.tree.columns - vim.fn.strdisplaywidth(text)) / 2)
  vim.api.nvim_buf_set_extmark(
    scene.buf,
    ns,
    row,
    0,
    { virt_text = { { text, group } }, virt_text_win_col = math.max(0, col) }
  )
end

local function paint_groups(alpha)
  local p = require("yggdrasil.themes").palette()
  local night = color.to_int(p.crust)
  local function shown(tone, share)
    return color.mix(night, color.to_int(tone), alpha * share)
  end
  vim.api.nvim_set_hl(0, "YggOpeningWords", { fg = shown(p.text, 1), bg = p.crust, bold = true })
  vim.api.nvim_set_hl(0, "YggOpeningHint", { fg = shown(p.subtext0, 0.8), bg = p.crust })
  vim.api.nvim_set_hl(0, "YggOpeningNight", { bg = p.crust })
end

local function draw(elapsed)
  if not vim.api.nvim_win_is_valid(scene.win) or actions.over(elapsed) then
    return M.close()
  end
  tree.draw(scene.buf, tree_ns, scene.tree, elapsed)
  vim.api.nvim_buf_clear_namespace(scene.buf, ns, 0, -1)
  local alpha = actions.words_alpha(elapsed)
  if alpha > 0 then
    paint_groups(alpha)
    centered(scene.tree.words_row, scene.words, "YggOpeningWords")
    centered(scene.tree.lines - 1, "press any key", "YggOpeningHint")
  end
end

-- the role on stage this week, or the franchise's own line when the region names nobody
local function words()
  local region = require("yggdrasil.themes").current()
  local billing = require("yggdrasil.title.actions").billing(region.character, region.title)
  return billing or require("yggdrasil.franchise").current().skin.title.subtitle or ""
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
  paint_groups(0)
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
  scene = { buf = buf, win = win, tree = planted, words = words() }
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
  end
  return false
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
      vim.notify("No opening here: " .. reason, vim.log.levels.WARN, { title = "Yggdrasil" })
    end)
  end, { desc = "Play the World Tree opening" })
end

return M
