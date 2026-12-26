-- The opening: once a day the World Tree grows out of the ground in the region's colors, the thread
-- climbs it, the worlds light up and the name rises over the water. All of it is text, so it plays
-- in any terminal with room for it, and yggdrasil/title greets the day where it cannot.
-- The first one of the week is a journey: the World Tree rises, you choose a world and dive into it.
-- :Opening plays it on demand and :Opening yggdrasil the journey, vim.g.yggdrasil_opening = false keeps the title screen.
local actions = require("yggdrasil.opening.actions")
local journey = require("yggdrasil.opening.journey")
local tree = require("yggdrasil.opening.tree")
local trips = require("yggdrasil.opening.actions.journey")
local motion = require("yggdrasil.motion")
local keys = require("yggdrasil.motion.actions.keys")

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

local function paint_night()
  vim.api.nvim_set_hl(0, "YggOpeningNight", { bg = require("yggdrasil.themes").palette().crust })
end

local function hush()
  if scene.sound then
    pcall(scene.sound.kill, scene.sound, 15)
    scene.sound = nil
  end
end

-- the journey ends where the opening of the chosen world begins
local function arrive()
  local trip = scene.trip
  hush()
  if trip.chosen then
    -- nobody sees the colors turn behind the night, so they turn at once
    require("yggdrasil.themes").apply(trips.world(trip).region, { duration = 0 })
    paint_night()
  end
  scene.trip, scene.from = nil, nil
  scene.tree = tree.replant(scene.tree, {})
  scene.words = tree.caption()
  scene.sound = require("yggdrasil.title").start_music()
end

local function draw_journey(elapsed)
  local trip = scene.trip
  trips.advance(trip, elapsed)
  if trip.phase == "arrived" then
    return arrive()
  end
  local p, planted = require("yggdrasil.themes").palette(), scene.tree
  -- a tree that waits for an answer settles on fewer colors
  planted.grown = trip.phase ~= "rise"
  planted.held, planted.dived = trips.held(trip, elapsed), trips.dived(trip, elapsed)
  planted.words = trips.words(trip, elapsed, planted, { text = p.text, hint = p.subtext0 })
  tree.draw(scene.buf, tree_ns, planted, trips.clock(trip, elapsed))
end

local function draw_world(elapsed)
  scene.from = scene.from or elapsed
  local since = elapsed - scene.from
  if actions.over(since) then
    return M.close()
  end
  scene.tree.words = words_at(since)
  tree.draw(scene.buf, tree_ns, scene.tree, since)
end

local function draw(elapsed)
  if not vim.api.nvim_win_is_valid(scene.win) then
    return M.close()
  end
  scene.elapsed = elapsed
  if scene.trip then
    return draw_journey(elapsed)
  end
  return draw_world(elapsed)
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
  paint_night()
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

local function open(planted, trip)
  local buf, win = open_window(planted.columns, planted.lines)
  scene = { buf = buf, win = win, tree = planted, trip = trip, from = 0, elapsed = 0 }
  if trip then
    -- the tree has its own theme, the world's waits until you arrive, and so do the characters
    scene.sound = require("yggdrasil.sound").play("title", { shared = true })
  else
    scene.words = tree.caption()
    scene.sound = require("yggdrasil.title").start_music()
  end
  scene.loop =
    motion.loop({ interval = FRAME_MS, from_start = true, on_tick = draw, on_fail = M.close })
end

--- Ends the opening and gives the screen back.
---@return false so the loop that drew it stops
function M.close()
  local old = scene
  if old then
    hush()
  end
  scene = nil
  if old then
    if old.loop then
      old.loop:stop()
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

local function start(fallback, place, trip)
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
    open(planted, trip)
  end, place)
end

--- Plays the opening, or hands over to the fallback with the reason it cannot play here.
---@param fallback fun(reason: string)
function M.play(fallback)
  start(fallback)
end

--- Plays the journey: the World Tree, the choice of a world, the way there and its opening.
---@param fallback fun(reason: string)
function M.travel(fallback)
  local worlds = journey.worlds()
  if #worlds == 0 then
    return M.play(fallback)
  end
  local trip = trips.begin(worlds, require("yggdrasil.themes").current().name)
  start(fallback, journey.place(worlds, trips.world(trip).order), trip)
end

--- Starts the day: with the journey the first time of the week, with the world's opening after that.
---@param fallback fun(reason: string)
function M.greet(fallback)
  if blocked() or not journey.due() then
    return M.play(fallback)
  end
  journey.remember()
  M.travel(fallback)
end

local function press(key)
  if not scene then
    return
  end
  local trip = scene.trip
  if not trip then
    return M.close()
  end
  local at, phase = trip.at, trip.phase
  trips.press(trip, key, scene.elapsed)
  if trip.at ~= at then
    tree.aim(scene.tree, trips.world(trip).order)
  end
  if trip.phase == "travel" and phase ~= "travel" then
    hush()
    require("yggdrasil.sound").play("portal")
  end
end

function M.setup()
  vim.on_key(function(_, typed)
    if not scene then
      return
    end
    -- what a mapping turns a key into is swallowed with it, and so is the mouse, only the key itself
    -- counts. A click also moves a journey on, which is a choice and not a door out
    local key = vim.fn.keytrans(typed or "")
    local kind = keys.kind(key)
    if kind == "key" or (kind == "click" and scene.trip) then
      vim.schedule(function()
        press(key)
      end)
    end
    return ""
  end, ns)
  local group = vim.api.nvim_create_augroup("yggdrasil_opening", { clear = true })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = refit })
  vim.api.nvim_create_user_command("Opening", function(cmd)
    local play = cmd.args == "yggdrasil" and M.travel or M.play
    play(function(reason)
      vim.notify("No opening here: " .. reason, vim.log.levels.WARN, { title = "Opening" })
    end)
  end, {
    nargs = "?",
    complete = function()
      return { "yggdrasil" }
    end,
    desc = "Play the opening of your world, or the journey from Yggdrasil",
  })
end

return M
