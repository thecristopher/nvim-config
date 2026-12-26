-- Watches for a long idle in normal mode, then lays a dim veil over the editor with embers
-- drifting up through it, a typewriter waiting, or the repo's
-- World Tree swaying over the water. Inside
-- Ghostty the idle is Ghostty's as a whole (yggdrasil/rest/ghostty.lua), so every tab rests at once and
-- the rest is shared (yggdrasil/rest/shared.lua): resting or waking in one tab does it in all of them.
-- The key that wakes you is swallowed so it never edits anything.
local actions = require("yggdrasil.rest.actions")
local ghostty = require("yggdrasil.rest.ghostty")
local shared = require("yggdrasil.rest.shared")
local embers = require("yggdrasil.hub.actions")
local banner = require("yggdrasil.banner.actions")
local motion = require("yggdrasil.motion")
local color = require("yggdrasil.motion.actions")
local tree = require("yggdrasil.opening.tree")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_rest")
local tree_ns = vim.api.nvim_create_namespace("yggdrasil_rest_tree")
local FRAME_MS = 50
-- leaves in the wind need no more than this, and a rest can last the whole lunch
local TREE_FRAME_MS = 160
local last_input = vim.uv.now()
local scene

local function paint_groups(elapsed)
  local p = require("yggdrasil.themes").palette()
  local veil = p.crust
  local veil_int = color.to_int(veil)
  local blend = banner.blend_for(actions.veil_alpha(elapsed))
  local text = actions.text_alpha(elapsed)
  local function text_group(name, fg, extra)
    vim.api.nvim_set_hl(
      0,
      name,
      vim.tbl_extend("force", {
        fg = color.mix(veil_int, color.to_int(fg), text),
        bg = veil,
        blend = blend,
      }, extra or {})
    )
  end
  vim.api.nvim_set_hl(0, "YggRestVeil", { bg = veil, blend = blend })
  text_group("YggRestTitle", p.yellow, { bold = true })
  text_group("YggRestSub", p.subtext0, { italic = true })
  text_group("YggRestHint", p.overlay1, { italic = true })
  for level = 1, embers.EMBER_LEVELS do
    local hue =
      color.mix(color.to_int(p.peach), color.to_int(p.yellow), level / embers.EMBER_LEVELS)
    vim.api.nvim_set_hl(0, "YggRestEmber" .. level, {
      fg = color.mix(veil_int, hue, 0.3 + 0.7 * level / embers.EMBER_LEVELS),
      bg = veil,
      blend = blend,
    })
  end
end

-- typed lines grow letter by letter with a blinking key cursor, the rest are written in full
local function line_text(line, elapsed)
  if not line.typed then
    return line.text
  end
  local written, done = actions.typed(line.text, elapsed)
  local cursor = (not done or math.floor(elapsed / 530) % 2 == 0) and "▌" or " "
  return written .. cursor
end

-- the tree paints itself, so the veil under it only needs its fade, and again after a colorscheme
-- clears it, or the editor would show through
local function darken(s, elapsed)
  if s.dark and next(vim.api.nvim_get_hl(0, { name = "YggRestVeil" })) then
    return
  end
  paint_groups(elapsed)
  s.dark = elapsed >= actions.FADE_MS
end

local function draw_tree(s, elapsed)
  if not s.tree then
    return
  end
  local age = elapsed - s.planted
  if actions.sways(age, motion.focused()) then
    for _, line in ipairs(s.tree.words) do
      line.alpha = actions.text_alpha(age)
    end
    tree.draw(s.buf, tree_ns, s.tree, age)
  end
end

local function draw(s, elapsed)
  if not vim.api.nvim_win_is_valid(s.win) then
    return false
  end
  s.elapsed = elapsed
  if s.shown_style == "world_tree" then
    darken(s, elapsed)
    return draw_tree(s, elapsed)
  end
  paint_groups(elapsed)
  local dt = elapsed - (s.last or elapsed)
  s.last = elapsed

  vim.api.nvim_buf_clear_namespace(s.buf, ns, 0, -1)
  for _, line in ipairs(s.text) do
    vim.api.nvim_buf_set_extmark(s.buf, ns, line.row, 0, {
      virt_text = { { line_text(line, elapsed), line.group } },
      virt_text_win_col = line.col,
      priority = 200,
    })
  end
  if s.shown_style ~= "embers" then
    return
  end

  local alive = {}
  for _, ember in ipairs(s.embers) do
    embers.step_ember(ember, dt)
    if embers.ember_alive(ember) then
      table.insert(alive, ember)
    end
  end
  while #alive < embers.ember_budget(s.width, s.height) * 1.5 and math.random() < 0.4 do
    table.insert(alive, embers.spawn_ember(math.random, s.width, s.height))
  end
  s.embers = alive

  for _, ember in ipairs(alive) do
    local row, col = math.floor(ember.y), math.floor(ember.x)
    if row >= 0 and row < s.height and col >= 0 and col < s.width and not s.text_rows[row] then
      local glyph, level = embers.ember_look(ember)
      vim.api.nvim_buf_set_extmark(s.buf, ns, row, 0, {
        virt_text = { { glyph, "YggRestEmber" .. level } },
        virt_text_win_col = col,
        priority = 100,
      })
    end
  end
end

--- Tells whether the editor is resting right now.
---@return boolean
function M.resting()
  return scene ~= nil
end

--- Milliseconds since this nvim last saw a key, 0 while nobody listens for them.
---@return integer
function M.quiet_ms()
  return M.watch and vim.uv.now() - last_input or 0
end

local function close_scene(s)
  s.loop:stop()
  pcall(vim.api.nvim_win_close, s.win, true)
  pcall(vim.api.nvim_buf_delete, s.buf, { force = true })
end

-- the rest sound can be a whole save room theme, it ends when you wake or leave Ghostty
local function stop_music()
  if scene and scene.sound then
    pcall(scene.sound.kill, scene.sound, 15)
    scene.sound = nil
  end
end

-- coming back to a tab that still rests starts its music again, sound stays quiet out of focus
local function resume_music()
  if scene and not scene.sound then
    scene.sound = require("yggdrasil.sound").play("rest")
  end
end

--- Wakes from the rest, and every other tab with it unless this one only follows another.
---@param opts? { follow?: boolean } follow wakes because another tab woke, quietly
function M.wake(opts)
  if not scene then
    return
  end
  local s = scene
  close_scene(s)
  stop_music()
  scene = nil
  -- waking counts as someone here, even when another tab took the key
  last_input = vim.uv.now()
  if opts and opts.follow then
    return
  end
  shared.write(false)
  require("yggdrasil.voice").say("woke")
  -- whatever Claude finished while you were away is told after the welcome back
  local since = s.since
  pcall(function()
    require("yggdrasil.summon").recap_since(since)
  end)
end

local function lay_words(s)
  s.text = actions.layout(s.width, s.height, require("yggdrasil.themes").current().title, {
    style = s.shown_style,
    ribbons = require("yggdrasil.results").current().saves,
  })
  s.text_rows = {}
  for _, line in ipairs(s.text) do
    s.text_rows[line.row] = true
  end
end

-- the tree lands a moment after the veil, git counts its leaves first
local function plant_tree(s)
  local buf, words = s.buf, require("yggdrasil.franchise").current().words
  tree.plant(function(planted)
    if s.buf ~= buf then
      return
    end
    local themes = require("yggdrasil.themes")
    planted.words = actions.tree_words(words, themes.current().title, planted)
    for _, line in ipairs(planted.words) do
      line.fg = themes.palette()[line.tone]
    end
    s.tree, s.planted = planted, s.elapsed
  end, { grown = true, owner = "Rest", name = actions.carved_word(words) })
end

-- the veil sized to the editor right now, with its words laid out and its clock ticking
local function open_scene(s)
  local width, height = vim.o.columns, vim.o.lines
  s.width, s.height, s.embers = width, height, {}
  s.shown_style = actions.style_for(s.style, width, height)
  s.tree, s.last, s.elapsed, s.dark = nil, nil, 0, false
  lay_words(s)

  paint_groups(0)
  s.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[s.buf].bufhidden = "wipe"
  local blank = (" "):rep(width)
  local lines = {}
  for index = 1, height do
    lines[index] = blank
  end
  vim.api.nvim_buf_set_lines(s.buf, 0, -1, false, lines)

  s.win = vim.api.nvim_open_win(s.buf, false, {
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
  vim.wo[s.win].winblend = 1
  vim.wo[s.win].winhighlight = "Normal:YggRestVeil"

  -- the rest usually begins while another app is in front, a sleeping loop would leave the veil
  -- transparent on its first frame and only hide the HUD behind it
  local on_tree = s.shown_style == "world_tree"
  s.loop = motion.loop({
    interval = on_tree and TREE_FRAME_MS or FRAME_MS,
    unfocused = true,
    on_tick = function(elapsed)
      return draw(s, elapsed)
    end,
    -- a rest that cannot be drawn lifts here alone, the other tabs keep theirs
    on_fail = function()
      M.wake({ follow = true })
    end,
  })
  if on_tree then
    plant_tree(s)
  end
end

--- Rests, and every other tab with it unless this one only follows another.
---@param opts? { follow?: boolean } follow rests because another tab did, without a word
function M.rest(opts)
  if scene then
    return
  end
  local follow = opts and opts.follow
  local s = { style = require("yggdrasil.franchise").mechanic("rest"), since = os.time() }
  s.sound = require("yggdrasil.sound").play("rest")
  if not follow then
    shared.write(true)
    require("yggdrasil.voice").say("resting", nil, { quiet = true })
  end
  open_scene(s)
  scene = s
end

-- matches what another tab did since the last look: rested, or woke
local function follow_others()
  local here = { mode = vim.api.nvim_get_mode().mode, own = vim.uv.now() - last_input }
  local move = shared.pending(scene ~= nil, here)
  if move == "rest" then
    M.rest({ follow = true })
  elseif move == "wake" then
    M.wake({ follow = true })
  end
end

-- a resize is not someone coming back, the veil is drawn again at the new size and keeps resting
local function fit_to_screen()
  if not scene then
    return
  end
  close_scene(scene)
  open_scene(scene)
end

-- Ghostty's idle when it can answer, so a tab nobody touched does not rest while another is in use
local function idle_ms()
  local own = vim.uv.now() - last_input
  if not ghostty.available() then
    return own
  end
  if actions.asks(own, ghostty.idle(), vim.g.yggdrasil_rest_after) then
    ghostty.refresh()
  end
  return actions.idle(own, ghostty.idle())
end

local WATCH_MS = 5000
-- the app that takes the front is there a moment after this one loses the focus
local LEAVE_MS = 1000

local function may_rest()
  return motion.enabled() and vim.g.yggdrasil_rest ~= false
end

-- tells apart leaving Ghostty from going to another of its tabs, so the idle counts from now
local function left()
  stop_music()
  if may_rest() and ghostty.available() then
    vim.defer_fn(ghostty.refresh, LEAVE_MS)
  end
end

local function watch()
  follow_others()
  if scene or not may_rest() then
    return
  end
  local ready = actions.should_rest({
    idle = idle_ms(),
    after = vim.g.yggdrasil_rest_after,
    mode = vim.api.nvim_get_mode().mode,
    enabled = true,
    resting = false,
  })
  if ready then
    M.rest()
  end
end

function M.setup()
  shared.start()
  vim.on_key(function(_, typed)
    local key = vim.fn.keytrans(typed or "")
    if not actions.wakes(key) then
      -- the mouse never wakes it, and while resting it does not reach the editor either
      return scene and "" or nil
    end
    last_input = vim.uv.now()
    if scene then
      vim.schedule(M.wake)
      return ""
    end
  end, ns)

  -- a plain timer and not a motion loop, which would sleep in the tabs out of focus: every tab
  -- has to rest the moment Ghostty goes idle, so it is already resting when you come back to it.
  -- Checking every few seconds is plenty when the threshold is measured in minutes
  M.watch = assert(vim.uv.new_timer())
  M.watch:start(WATCH_MS, WATCH_MS, vim.schedule_wrap(watch))

  local group = vim.api.nvim_create_augroup("yggdrasil_rest", { clear = true })
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = fit_to_screen })
  -- coming to this tab shows what the others did right away, not on the next tick, and the music
  -- waits for yggdrasil/sound to know it has the focus again
  vim.api.nvim_create_autocmd("FocusGained", {
    group = group,
    callback = function()
      follow_others()
      vim.schedule(resume_music)
    end,
  })
  vim.api.nvim_create_autocmd("FocusLost", { group = group, callback = left })
  vim.api.nvim_create_user_command("Rest", function()
    M.rest()
  end, { desc = "Rest at a Site of Grace or Safe Room" })
end

return M
