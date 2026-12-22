-- The title screen: the franchise's name in big letters over a dark veil, once a day per franchise
-- and every time :Franchise switches worlds. Any key lifts it and is swallowed, like the rest screen.
-- :Title shows it on demand, vim.g.yggdrasil_title = false keeps it from showing on its own.
local actions = require("yggdrasil.title.actions")
local banner = require("yggdrasil.banner.actions")
local motion = require("yggdrasil.motion")
local color = require("yggdrasil.motion.actions")

local M = {}

local ns = vim.api.nvim_create_namespace("yggdrasil_title")
local state_file = vim.fn.stdpath("state") .. "/yggdrasil_title"
local scene
-- the title's music is playing, so the characters hold their lines until it ends. Each show gets
-- its own number, so the cap of an earlier show never ends the music of a later one
local music = { playing = false, show = 0 }

-- how many shades a drifting particle twinkles through
local MOTE_LEVELS = 4

local function lore()
  return require("yggdrasil.franchise").current()
end

local function paint_groups(elapsed)
  local p = require("yggdrasil.themes").palette()
  local veil = color.to_int(p.crust)
  local title = color.to_int(scene.title.color)
  local alpha = actions.alpha(elapsed)
  local ground = color.mix(color.to_int(p.base), veil, alpha)
  -- Raccoon City's sign hangs on a failing light, the letters stutter now and then
  local light = scene.title.style == "drip" and actions.flicker(elapsed) or 1
  for level = 1, actions.LEVELS do
    local glint = color.mix(title, 0xFFFFFF, (level - 1) / (actions.LEVELS - 1) * 0.65)
    vim.api.nvim_set_hl(
      0,
      "YggTitle" .. level,
      { fg = color.mix(veil, glint, alpha * light), bg = ground, bold = true }
    )
  end
  vim.api.nvim_set_hl(
    0,
    "YggTitleDrip",
    { fg = color.mix(veil, color.mix(title, 0x000000, 0.3), alpha), bg = ground }
  )
  local bulb = color.mix(color.to_int(p.peach), 0xFFFFFF, 0.35)
  vim.api.nvim_set_hl(0, "YggTitleBulbOn", { fg = color.mix(veil, bulb, alpha), bg = ground })
  vim.api.nvim_set_hl(
    0,
    "YggTitleBulbOff",
    { fg = color.mix(veil, color.to_int(p.surface2), alpha), bg = ground }
  )
  local tone = color.mix(color.to_int(p.pink), 0xFFFFFF, 0.35)
  vim.api.nvim_set_hl(0, "YggTitleBulbTone", { fg = color.mix(veil, tone, alpha), bg = ground })
  vim.api.nvim_set_hl(
    0,
    "YggTitleHeader",
    { fg = color.mix(veil, color.mix(title, 0xFFFFFF, 0.2), alpha), bg = ground, bold = true }
  )
  local particles = scene.title.particles
  -- particles wear the title's color unless the world names a palette tone for them, like ash
  local mote = particles and particles.tone and color.to_int(p[particles.tone]) or title
  for level = 1, MOTE_LEVELS do
    local glow = alpha * level / MOTE_LEVELS
    vim.api.nvim_set_hl(
      0,
      "YggTitleMote" .. level,
      { fg = color.mix(veil, mote, glow), bg = ground }
    )
  end
  vim.api.nvim_set_hl(
    0,
    "YggTitleSub",
    { fg = color.mix(veil, color.to_int(p.subtext0), alpha), bg = ground, italic = true }
  )
  local blink = math.floor(elapsed / 700) % 2 == 0 and alpha or alpha * 0.35
  vim.api.nvim_set_hl(
    0,
    "YggTitleHint",
    { fg = color.mix(veil, color.to_int(p.overlay2), blink), bg = ground }
  )
  -- an opaque veil fading from the region's base into crust: a blended one lets every character
  -- of the screen underneath show through its blank cells and tangle with the letters
  vim.api.nvim_set_hl(0, "YggTitleVeil", { bg = ground })
end

-- one row of letters as chunks, every cell taking the shimmer's level at its column; `offset` is
-- where the row starts against the widest piece, so the ring and the letters shimmer as one
local function row_chunks(text, elapsed, offset)
  local chunks = {}
  local width = scene.shimmer_width
  for col, char in ipairs(vim.fn.split(text, "\\zs")) do
    local level = scene.title.style == "shimmer"
        and actions.shimmer_level(col - 1 + (offset or 0), elapsed, width)
      or 1
    local group = "YggTitle" .. level
    local last = chunks[#chunks]
    if last and last[2] == group then
      last[1] = last[1] .. char
    else
      table.insert(chunks, { char, group })
    end
  end
  return chunks
end

local function put(row, col, chunks)
  if row < 0 or row >= scene.height then
    return
  end
  vim.api.nvim_buf_set_extmark(
    scene.buf,
    ns,
    row,
    0,
    { virt_text = chunks, virt_text_win_col = col, priority = 100 }
  )
end

local function draw_drips(elapsed)
  for _, drip in ipairs(scene.drips) do
    local length = actions.drip_length(drip.depth, elapsed)
    for depth = 1, length do
      put(
        scene.top + #scene.rows + depth - 1,
        scene.col + drip.col,
        { { depth == length and "▾" or "┃", "YggTitleDrip" } }
      )
    end
  end
end

local function draw_bulbs(elapsed)
  for index, bulb in ipairs(scene.bulbs) do
    local group = "YggTitleBulbOff"
    if actions.bulb_lit(index, elapsed) then
      group = actions.bulb_tone(index) == 1 and "YggTitleBulbOn" or "YggTitleBulbTone"
    end
    put(scene.top + bulb.row, scene.col + bulb.col, { { "●", group } })
  end
  if scene.title.header then
    local header = banner.spaced(scene.title.header)
    put(
      scene.top - 3,
      banner.center_col(scene.width, vim.fn.strdisplaywidth(header)),
      { { header, "YggTitleHeader" } }
    )
  end
end

-- the box the name, its ring and its subtitle fill, kept clear of particles
local function covered(row, col)
  local box = scene.box
  return row >= box.top and row <= box.bottom and col >= box.left and col <= box.right
end

local function draw_particles(elapsed)
  local opts = scene.title.particles
  for _, mote in ipairs(actions.particles(scene.width, scene.height, elapsed, opts)) do
    if not covered(mote.row, mote.col) then
      local level = math.max(1, math.ceil(mote.glow * MOTE_LEVELS))
      put(mote.row, mote.col, { { mote.glyph, "YggTitleMote" .. level } })
    end
  end
end

-- the subtitle as each world sets it: typed at a typewriter, framed between rules or plain
local function subtitle_chunks(elapsed)
  local text = banner.spaced(scene.subtitle or "")
  if scene.title.typewriter then
    local typed, caret = actions.typed(text, elapsed)
    local full = vim.fn.strdisplaywidth(text)
    return { { typed, "YggTitleSub" }, { caret, "YggTitleHeader" } }, full + 1
  end
  if scene.title.gem then
    text = actions.flourish(text, scene.title.gem)
  end
  return { { text, "YggTitleSub" } }, vim.fn.strdisplaywidth(text)
end

local function draw(elapsed)
  if not vim.api.nvim_win_is_valid(scene.win) then
    return false
  end
  if elapsed > actions.AUTO_CLOSE_MS then
    return M.close()
  end
  paint_groups(elapsed)
  vim.api.nvim_buf_clear_namespace(scene.buf, ns, 0, -1)
  if scene.title.particles then
    draw_particles(elapsed)
  end
  for index, text in ipairs(scene.ring) do
    put(scene.top - #scene.ring + index - 1, scene.ring_col, row_chunks(text, elapsed, 0))
  end
  for index, text in ipairs(scene.rows) do
    put(scene.top + index - 1, scene.col, row_chunks(text, elapsed, scene.col - scene.ring_col))
  end
  if scene.title.style == "drip" then
    draw_drips(elapsed)
  end
  if scene.title.style == "marquee" then
    draw_bulbs(elapsed)
  end
  local sub, sub_width = subtitle_chunks(elapsed)
  put(scene.subtitle_row, banner.center_col(scene.width, sub_width), sub)
  local hint = scene.title.hint or "press any key"
  put(scene.height - 3, banner.center_col(scene.width, #hint), { { hint, "YggTitleHint" } })
end

-- big letters when they fit, the letterspaced name when the window is too narrow for them
local function title_rows(text, width, style)
  local rows = actions.big(text, actions.font_for(style))
  if vim.fn.strdisplaywidth(rows[1]) <= width - 4 then
    return rows
  end
  return { banner.spaced(text) }
end

local function open_scene()
  local width, height = vim.o.columns, vim.o.lines
  scene = { width = width, height = height, title = lore().skin.title }
  scene.rows = title_rows(scene.title.text, width, scene.title.style)
  scene.drips = #scene.rows > 1 and actions.drips(scene.rows[#scene.rows]) or {}
  -- the drips start from the clean letters, then the sign wears down around them
  if scene.title.style == "drip" and #scene.rows > 1 then
    scene.rows = actions.grime(scene.rows)
  end
  -- a marquee bills who she plays tonight, every other world keeps its own line
  local region = require("yggdrasil.themes").current()
  scene.subtitle = scene.title.billing and actions.billing(region.character, region.title)
    or scene.title.subtitle
  local letters_width = vim.fn.strdisplaywidth(scene.rows[1])
  scene.bulbs = actions.bulbs(letters_width, #scene.rows)
  scene.top = math.floor(height * 0.32)
  scene.col = banner.center_col(width, letters_width)
  -- the Lands Between write their name under the arc of the ring
  scene.ring = {}
  local ring_rows = math.min(actions.RING_ROWS, scene.top - 1)
  if scene.title.style == "shimmer" and #scene.rows > 1 and ring_rows >= 3 then
    scene.ring = actions.ring(ring_rows, math.min(width - 2, letters_width + actions.RING_REACH))
  end
  local ring_width = scene.ring[1] and vim.fn.strdisplaywidth(scene.ring[1]) or letters_width
  scene.ring_col = banner.center_col(width, ring_width)
  scene.shimmer_width = math.max(ring_width, letters_width)
  scene.subtitle_row = scene.top + #scene.rows + actions.DRIP_DEPTH + 1
  local widest = math.max(ring_width, letters_width) + actions.FLOURISH_REACH * 2
  scene.box = {
    top = scene.top - math.max(#scene.ring, 3) - 1,
    bottom = scene.subtitle_row + 1,
    left = banner.center_col(width, widest) - 3,
    right = banner.center_col(width, widest) + widest + 3,
  }

  scene.buf = vim.api.nvim_create_buf(false, true)
  vim.bo[scene.buf].bufhidden = "wipe"
  local blank, lines = (" "):rep(width), {}
  for row = 1, height do
    lines[row] = blank
  end
  vim.api.nvim_buf_set_lines(scene.buf, 0, -1, false, lines)
  scene.win = vim.api.nvim_open_win(scene.buf, false, {
    relative = "editor",
    row = 0,
    col = 0,
    width = width,
    height = height,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = 260,
    noautocmd = true,
  })
  -- floats inherit the global winblend, and any blend lets the screen underneath show through
  vim.wo[scene.win].winblend = 0
  vim.wo[scene.win].winhighlight = "Normal:YggTitleVeil"
end

--- Lifts the title screen.
function M.close()
  if not scene then
    return
  end
  if scene.loop then
    scene.loop:stop()
  end
  -- the music belongs to the title screen, so it stops when the screen lifts
  if scene.sound then
    pcall(scene.sound.kill, scene.sound, 15)
  end
  pcall(vim.api.nvim_win_close, scene.win, true)
  pcall(vim.api.nvim_buf_delete, scene.buf, { force = true })
  scene = nil
  return false
end

local function music_over(show)
  if not music.playing or music.show ~= show then
    return
  end
  music.playing = false
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTitleMusicOver", modeline = false })
end

--- Whether the title screen's music is still playing, so nobody talks over it.
---@return boolean
function M.music_playing()
  return music.playing
end

--- Starts the title's music and holds the characters' lines until it ends. The opening plays it too.
---@return table|nil sound what is playing, to stop it when the screen lifts
function M.start_music()
  music.show = music.show + 1
  local show = music.show
  local over = function()
    music_over(show)
  end
  local sound = require("yggdrasil.sound").play("title", { on_done = over })
  music.playing = sound ~= nil
  if music.playing then
    -- a player that never says the music ended still lets the characters speak
    vim.defer_fn(over, actions.MUSIC_MAX_MS)
  end
  -- held by yggdrasil/voice until the music ends
  require("yggdrasil.voice").say("title_shown", nil, { quiet = true })
  return sound
end

--- Shows the franchise's title screen, unless animations are stilled.
function M.show()
  if scene or not motion.enabled() then
    return
  end
  open_scene()
  scene.sound = M.start_music()
  scene.loop = motion.loop({ interval = 50, on_tick = draw })
end

local function remember_today()
  require("yggdrasil.utils").write_state(
    state_file,
    { tostring(os.date("%Y-%m-%d")) .. " " .. lore().name }
  )
end

local function first_today()
  local ok, lines = pcall(vim.fn.readfile, state_file, "", 1)
  return not actions.shown_today(ok and lines[1] or nil, tostring(os.date("%Y-%m-%d")), lore().name)
end

--- Tells whether the title screen still has to show today for this franchise.
---@return boolean
function M.due_today()
  return vim.g.yggdrasil_title ~= false and first_today()
end

local function show_and_remember()
  if vim.g.yggdrasil_title == false then
    return
  end
  remember_today()
  M.show()
end

-- the day starts with the World Tree where the terminal can draw it, the title screen elsewhere
local function greet_the_day()
  if vim.g.yggdrasil_title == false then
    return
  end
  remember_today()
  require("yggdrasil.opening").play(M.show)
end

function M.setup()
  vim.on_key(function()
    if not scene then
      return
    end
    vim.schedule(M.close)
    return ""
  end, ns)

  local group = vim.api.nvim_create_augroup("yggdrasil_title", { clear = true })
  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    callback = function()
      if first_today() then
        vim.defer_fn(greet_the_day, 400)
      end
    end,
  })
  vim.api.nvim_create_autocmd(
    "User",
    { group = group, pattern = "YggdrasilFranchise", callback = show_and_remember }
  )
  vim.api.nvim_create_autocmd("VimResized", { group = group, callback = M.close })
  vim.api.nvim_create_user_command("Title", M.show, { desc = "Show the franchise's title screen" })
end

return M
