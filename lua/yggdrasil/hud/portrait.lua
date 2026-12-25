-- The champion's portrait inside the HUD: a small float over the space the view leaves for it.
-- chafa draws it in half blocks into a terminal buffer, or snacks draws real pixels where the
-- terminal speaks the kitty graphics protocol. Renders are cached so moving around never redraws them.
-- Each image lives in its own slot ("hud" by default, "music" for the album cover), so drawing or
-- closing one never takes another off the screen.
local M = {}

local rendered = require("yggdrasil.hud.actions.cache").new(32, 4 * 1024 * 1024)
local views = {}
-- slot -> the show() arguments asked for while the terminal had not said whether it draws pixels
local waiting = {}

local function close_window(view)
  if not view then
    return
  end
  if view.placement and view.placement.close then
    pcall(view.placement.close, view.placement)
  end
  if view.job then
    pcall(view.job.kill, view.job, 15)
    view.job = nil
  end
  if vim.api.nvim_win_is_valid(view.win) and vim.api.nvim_win_get_buf(view.win) == view.buf then
    pcall(vim.api.nvim_win_close, view.win, true)
  end
  pcall(vim.api.nvim_buf_delete, view.buf, { force = true })
end

--- Removes the image in a slot.
---@param slot string|nil defaults to "hud"
function M.close(slot)
  slot = slot or "hud"
  waiting[slot] = nil
  close_window(views[slot])
  views[slot] = nil
end

local function cache_key(file, anchor)
  local stat = vim.uv.fs_stat(file)
  return ("%s|%d:%d|%dx%d"):format(
    file,
    stat and stat.mtime.sec or 0,
    stat and stat.mtime.nsec or 0,
    anchor.width,
    anchor.height
  )
end

local function open_float(parent, anchor, buf)
  return vim.api.nvim_open_win(buf, false, {
    relative = anchor.relative or "win",
    win = not anchor.relative and parent or nil,
    row = anchor.row,
    col = anchor.col,
    width = anchor.width,
    height = anchor.height,
    style = "minimal",
    border = "none",
    focusable = false,
    zindex = anchor.zindex or 45,
    mouse = false,
    noautocmd = true,
  })
end

M.stats = rendered.stats
local function render(file, anchor, done)
  local size = ("%dx%d"):format(anchor.width, anchor.height)
  return vim.system({
    "chafa",
    "--format=symbols",
    "--symbols=half",
    "--size=" .. size,
    "--colors=full",
    "--work=9",
    file,
  }, { timeout = 5000 }, done)
end

local warming = false
local function preload(view, file, anchor, slot)
  if slot ~= "hud" or warming or not require("yggdrasil.motion").enabled() then
    return
  end
  vim.defer_fn(function()
    if views[slot] ~= view or warming or not require("yggdrasil.motion").enabled() then
      return
    end
    local next_file = require("yggdrasil.hud.model").next_portrait()
    if not next_file or file == next_file or vim.fn.filereadable(next_file) == 0 then
      return
    end
    local key = cache_key(next_file, anchor)
    if rendered.has(key) then
      return
    end
    warming = true
    local ok = pcall(
      render,
      next_file,
      anchor,
      vim.schedule_wrap(function(res)
        warming = false
        if res.code == 0 and res.stdout then
          rendered.set(key, res.stdout)
        end
      end)
    )
    if not ok then
      warming = false
    end
  end, 400)
end

local function draw_with_chafa(view, file, anchor, slot)
  local ok, channel = pcall(vim.api.nvim_open_term, view.buf, {})
  if not ok then
    return M.close(slot)
  end
  local key = cache_key(file, anchor)
  local function send(output)
    if vim.api.nvim_buf_is_valid(view.buf) then
      -- Some chafa versions restore the cursor after the final newline. Feeding
      -- that newline to a full-height terminal scrolls the first pixel row away.
      local frame = output:gsub("\r?\n(\27%[%?25h)$", "%1"):gsub("\r?\n$", "")
      pcall(vim.api.nvim_chan_send, channel, frame)
    end
  end
  local cached = rendered.get(key)
  if cached then
    preload(view, file, anchor, slot)
    return send(cached)
  end
  local started = vim.uv.hrtime()
  view.job = render(
    file,
    anchor,
    vim.schedule_wrap(function(result)
      view.job = nil
      if views[slot] ~= view then
        return
      end
      if result.code ~= 0 or not result.stdout or not vim.api.nvim_buf_is_valid(view.buf) then
        return M.close(slot)
      end
      require("yggdrasil.engine").duration("portrait.render", started)
      rendered.set(key, result.stdout)
      preload(view, file, anchor, slot)
      send(result.stdout)
    end)
  )
end

-- snacks sends each image to the terminal once, so after the terminal reloads it has to be told
-- to send it again instead of pointing at a picture the terminal may have dropped
local function send_again(file)
  pcall(function()
    Snacks.image.image.new(file).sent = false
  end)
end

local function mtime(file)
  local stat = vim.uv.fs_stat(file)
  return stat and stat.mtime.sec or nil
end

-- snacks keeps its converted copy by path alone, so a recropped image would show its old pixels
-- forever, the copies older than the image are thrown away before snacks looks for them
local function forget_stale_copies(file)
  pcall(function()
    local copies = vim.tbl_map(function(step)
      return { file = step.file, mtime = mtime(step.file) }
    end, Snacks.image.convert.convert({ src = file }).steps)
    for _, stale in ipairs(require("yggdrasil.hud.actions").stale_copies(mtime(file) or 0, copies)) do
      vim.fs.rm(stale)
    end
  end)
end

-- A reload also drops images that are currently off screen. Resend those on demand.
local handed = {}
local generation = 0

-- snacks also keeps every image it loaded for the whole session, so a portrait recropped while nvim
-- runs is converted and sent to the terminal again instead of showing the pixels loaded before
local function reload_if_changed(file, fresh)
  local now = mtime(file)
  local before = handed[file]
  handed[file] = { mtime = now, generation = generation }
  if not before or before.mtime == now then
    if fresh or (before and before.generation ~= generation) then
      send_again(file)
    end
    return
  end
  pcall(function()
    local image = Snacks.image.image.new(file)
    image.sent = false
    image:convert()
    image:run()
  end)
end

-- Snacks keys terminal images by path. Give the dialogue its own image ID even
-- when the same expression is already displayed at HUD or editor scale.
local function dialogue_source(file)
  local dir = vim.fn.stdpath("cache") .. "/yggdrasil/dialogue"
  local path = dir .. "/" .. vim.fn.sha256(file) .. ".png"
  if vim.uv.fs_readlink(path) == file then
    return path
  end
  if pcall(vim.fn.mkdir, dir, "p") and vim.uv.fs_symlink(file, path) then
    return path
  end
  return file
end

--- Let the terminal decode an upcoming expression without opening a window.
---@param file string
function M.prime(file)
  if
    not (Snacks and Snacks.image and Snacks.image.image)
    or not require("yggdrasil.terminal").can_draw(file)
  then
    return
  end
  local source = dialogue_source(file)
  forget_stale_copies(source)
  reload_if_changed(source, false)
  pcall(Snacks.image.image.new, source)
end

local function draw_with_pixels(view, file, anchor, fresh, slot)
  if not (Snacks and Snacks.image and Snacks.image.placement) then
    return false
  end
  if slot == "companion" or vim.startswith(slot, "gesture_companion_") then
    file = dialogue_source(file)
  end
  forget_stale_copies(file)
  reload_if_changed(file, fresh)
  local blank = {}
  for row = 1, anchor.height do
    blank[row] = (" "):rep(anchor.width)
  end
  vim.api.nvim_buf_set_lines(view.buf, 0, -1, false, blank)
  local ok, placement = pcall(Snacks.image.placement.new, view.buf, file, {
    pos = { 1, 0 },
    inline = true,
    width = anchor.width,
    height = anchor.height,
  })
  if not ok or not placement then
    return false
  end
  view.placement = placement
  return true
end

local avatar_slots =
  { hud_face = true, editor_face = true, companion = true, expression_study = true }

-- Transparent pixels expose the portrait window. Match the surface beneath it.
local function avatar_background(parent)
  local float = vim.api.nvim_win_get_config(parent).relative ~= ""
  local mappings = "," .. vim.wo[parent].winhighlight
  local group = mappings:match(",Normal:([^,]+)")
    or (float and (mappings:match(",NormalFloat:([^,]+)") or "NormalFloat"))
    or "Normal"
  return ("Normal:%s,NormalNC:%s,NormalFloat:%s"):format(group, group, group)
end

local function open_view(parent, anchor, key, slot)
  local view = { key = key, buf = vim.api.nvim_create_buf(false, true) }
  vim.bo[view.buf].bufhidden = "wipe"
  view.win = open_float(parent, anchor, view.buf)
  -- snacks encodes which image goes in each cell in its color, any blend scrambles it into black
  vim.wo[view.win].winblend = 0
  if
    avatar_slots[slot]
    or slot == "music_companion"
    or (slot == "music" and vim.wo[parent].winhighlight:find("Normal:YggMusicGlow", 1, true))
    or slot == "companion_studio"
    or vim.startswith(slot, "gesture_")
  then
    vim.wo[view.win].winhighlight = avatar_background(parent)
  end
  vim.wo[view.win].wrap = false
  views[slot] = view
  return view
end

local function still_current(view, slot)
  return views[slot] == view
    and vim.api.nvim_buf_is_valid(view.buf)
    and vim.api.nvim_win_is_valid(view.win)
end

-- Ghostty can lose the first transfer while the window settles. Replay the HUD
-- once after the last resize, keeping the floats and their animation order intact.
local pending_pixels = {}
local replay_timer

local function replay_pixels(slot, view)
  if not still_current(view, slot) or vim.api.nvim_win_get_buf(view.win) ~= view.buf then
    return
  end
  local placement = view.placement
  if placement.closed or not vim.api.nvim_win_is_valid(view.drawn.parent) then
    return
  end
  -- Snacks caches both the transfer and the placement geometry. An unchanged
  -- grid would otherwise suppress the placement request even after a new send.
  placement.img.sent = false
  placement._state = nil
  placement:update()
end

local function queue_replay(slot, view)
  if slot ~= "hud" and slot ~= "hud_face" and not vim.startswith(slot, "gesture_hud_face_") then
    return false
  end
  local terminal = require("yggdrasil.terminal")
  if not terminal.name or terminal.name() ~= "ghostty" then
    return false
  end
  if not view.placement.img or not view.placement.update then
    return false
  end
  pending_pixels[slot] = view
  if replay_timer and not replay_timer:is_closing() then
    replay_timer:close()
  end
  local timer
  timer = vim.defer_fn(function()
    if replay_timer ~= timer then
      return
    end
    replay_timer = nil
    local batch = pending_pixels
    pending_pixels = {}
    for name, pending in pairs(batch) do
      replay_pixels(name, pending)
    end
  end, 500)
  replay_timer = timer
  return true
end

--- Shows an image at an anchor inside a window, unless the same one is already there.
---@param parent integer window the image sits in
---@param file string image path
---@param anchor { row: integer, col: integer, width: integer, height: integer, zindex?: integer, relative?: "editor" } zero based
---@param slot string|nil defaults to "hud"
---@param opts { fresh: boolean|nil }|nil fresh sends the image to the terminal again
function M.show(parent, file, anchor, slot, opts)
  slot = slot or "hud"
  opts = opts or {}
  local key = ("%s|%d:%d|%d|%d"):format(
    cache_key(file, anchor),
    anchor.row,
    anchor.col,
    parent,
    anchor.zindex or 45
  )
  local shown = views[slot]
  if
    shown
    and not opts.fresh
    and shown.key == key
    and still_current(shown, slot)
    and vim.api.nvim_win_get_buf(shown.win) == shown.buf
    and vim.api.nvim_win_get_width(shown.win) == anchor.width
    and vim.api.nvim_win_get_height(shown.win) == anchor.height
  then
    return
  end
  M.close(slot)
  if vim.fn.filereadable(file) == 0 or not vim.api.nvim_win_is_valid(parent) then
    return
  end
  -- drawing on a guess would make snacks settle on the wrong terminal, the image waits for the answer
  if require("yggdrasil.terminal").awaiting_images() then
    waiting[slot] = { parent, file, anchor, slot, opts }
    return
  end
  local view = open_view(parent, anchor, key, slot)
  view.drawn = { parent = parent, file = file, anchor = anchor }
  if
    require("yggdrasil.terminal").can_draw(file)
    and draw_with_pixels(view, file, anchor, opts.fresh, slot)
  then
    view.pixels = true
    queue_replay(slot, view)
    return
  end
  if vim.fn.executable("chafa") == 0 then
    return M.close(slot)
  end
  -- a failed pixel placement may leave its buffer behind or take it away, chafa starts on a clean one
  if not still_current(view, slot) or vim.api.nvim_buf_line_count(view.buf) > 1 then
    M.close(slot)
    view = open_view(parent, anchor, key, slot)
  end
  draw_with_chafa(view, file, anchor, slot)
end

--- Moves a prepared portrait across the panel without rebuilding its buffer.
---@param slot string
---@param zindex integer
function M.layer(slot, zindex)
  local view = views[slot]
  if view and still_current(view, slot) then
    view.drawn.anchor.zindex = zindex
    vim.api.nvim_win_set_config(view.win, { zindex = zindex })
  elseif waiting[slot] then
    waiting[slot][3].zindex = zindex
  end
end

-- a terminal reload can drop the pictures it was showing, so every pixel image is drawn again
local function redraw_pixels()
  generation = generation + 1
  local slots = {}
  for slot, view in pairs(views) do
    if view.pixels then
      slots[#slots + 1] = slot
    end
  end
  for _, slot in ipairs(slots) do
    local drawn = views[slot].drawn
    M.close(slot)
    M.show(drawn.parent, drawn.file, drawn.anchor, slot, { fresh = true })
  end
end

-- Snacks hides a placement if the file finishes loading in another tab.
local function restore_tab()
  local tab = vim.api.nvim_get_current_tabpage()
  for slot, view in pairs(views) do
    local placement = view.placement
    if
      placement
      and placement.hidden
      and placement.show
      and still_current(view, slot)
      and vim.api.nvim_win_get_tabpage(view.win) == tab
    then
      placement:show()
    end
  end
end

-- the images asked for while the terminal had not answered are drawn now that it has
local function draw_waiting()
  local pending = waiting
  waiting = {}
  for _, args in pairs(pending) do
    M.show(unpack(args, 1, 5))
  end
end

local resized = {}
local resize_pending = false
local function redraw_resized(ev)
  local windows = vim.v.event.windows or { tonumber(ev.match) }
  for slot, view in pairs(views) do
    if
      view.pixels
      and (ev.event == "VimResized" or vim.tbl_contains(windows, view.drawn.parent))
    then
      resized[slot] = true
    end
  end
  if resize_pending or not next(resized) then
    return
  end
  resize_pending = true
  -- HUD and dialogue callbacks choose the new anchors before pixel placements are rebuilt.
  vim.schedule(function()
    local pending = resized
    resized, resize_pending = {}, false
    for slot in pairs(pending) do
      local view = views[slot]
      if view and view.pixels and not queue_replay(slot, view) then
        local drawn = view.drawn
        M.show(drawn.parent, drawn.file, drawn.anchor, slot, { fresh = true })
      end
    end
  end)
end

local group = vim.api.nvim_create_augroup("yggdrasil_portrait", { clear = true })
vim.api.nvim_create_autocmd("TabEnter", { group = group, callback = restore_tab })
vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
  group = group,
  callback = redraw_resized,
})
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = "YggdrasilTerminalSettled",
  callback = redraw_pixels,
})
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = "YggdrasilImagesKnown",
  callback = draw_waiting,
})

return M
