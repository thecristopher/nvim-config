-- The HUD: the start screen dressed as the franchise's inventory. A cursor walks the slots with hjkl,
-- Tab changes category, Enter uses the item (or opens the COMMAND menu in Resident Evil), K checks it
-- and C combines it. The hub's ambient life (shimmer, weather, the quill) runs on top of it.
-- This file holds the state and the keys: the model, the colors, the floats and the window live in
-- their siblings.
local actions = require("yggdrasil.hud.actions")
local filters = require("yggdrasil.hud.actions.filters")
local floats = require("yggdrasil.hud.floats")
local items = require("yggdrasil.hud.items")
local life = require("yggdrasil.hud.life")
local model = require("yggdrasil.hud.model")
local window = require("yggdrasil.hud.window")
local world = require("yggdrasil.hud.world")

local M = {}

local reactions = {}
local function set_face(data)
  if data and data.character and vim.g.yggdrasil_avatars ~= false then
    reactions[data.character] = { face = data.face, line = data.line, at = vim.uv.now() }
  end
end
local paint = require("yggdrasil.hud.paint")
local state
local stdin_given = false

local style = world.style
local view = world.view

-- the HUD's state right now, so the motion loops can tell when the HUD they started on closed
local function current()
  return state
end

-- a tab in front of the HUD's own, where its images would be painted over somebody else's text
local function in_another_tab()
  return vim.api.nvim_win_get_tabpage(state.win) ~= vim.api.nvim_get_current_tabpage()
end

-- the HUD lives in whichever window shows its buffer, so a split that moves on to another buffer
-- or a closed zoom float hands it back instead of leaving the portrait behind
local function valid()
  if not state or not vim.api.nvim_buf_is_valid(state.buf) then
    return false
  end
  local showing = vim.fn.win_findbuf(state.buf)
  local win = actions.hud_window(vim.api.nvim_get_current_win(), state.win, showing)
  if not win then
    return false
  end
  state.win = win
  return true
end

-- drawing --------------------------------------------------------------------------------

-- the stage sits in the middle of the window, the weather drifts through the margins around it
local function frame_vertically(drawn, height)
  -- a scene reaches the top of the window
  local scene = drawn.anchors.tree and drawn.anchors.tree.scene
  local top = scene and 0 or math.max(0, math.floor((height - #drawn.lines) / 2))
  local lines = {}
  for _ = 1, top do
    table.insert(lines, "")
  end
  vim.list_extend(lines, drawn.lines)
  while #lines < height do
    table.insert(lines, "")
  end
  for _, mark in ipairs(drawn.marks) do
    mark[1] = mark[1] + top
  end
  drawn.cursor.row = drawn.cursor.row + top
  for _, anchor in pairs(drawn.anchors) do
    anchor.row = anchor.row + top
  end
  for _, hit in ipairs(drawn.hits or {}) do
    hit.row = hit.row + top
  end
  drawn.lines = lines
  return drawn
end

local function place_cursor(lines, cursor)
  local line = lines[cursor.row]
  if not line then
    return
  end
  pcall(vim.api.nvim_win_set_cursor, state.win, { cursor.row, actions.byte_col(line, cursor.col) })
  vim.api.nvim_win_call(state.win, function()
    vim.fn.winrestview({ topline = 1, leftcol = 0 })
  end)
end

-- another float can ask for the portrait to step aside, the terminal paints images over every window
local portrait_hidden = false
-- where the HUD was left, so opening it again lands on the same tab and slot
local last_place = nil

-- under the tree's scene the whole window is its night
local function dim_the_room(night)
  state.night = night
  if world.nightfall(night) then
    life.define_highlights()
  end
  local wanted = night and "Normal:YggHudNight,NormalNC:YggHudNight,EndOfBuffer:YggHudNight" or ""
  local options = vim.wo[state.win][0]
  if options.winhighlight ~= wanted then
    options.winhighlight = wanted
  end
end

--- Redraws the HUD, and gathers its items again first when reload is true.
---@param reload boolean|nil
function M.refresh(reload)
  if not valid() then
    return
  end
  -- it catches up when you come back to it. A new tab holds the HUD's buffer for an instant before its
  -- own, enough for the portraits to follow it there, so they leave too
  if in_another_tab() then
    state.outdated = true
    require("yggdrasil.voice.motion.player").close("hud_face")
    require("yggdrasil.hud.portrait").close()
    return
  end
  -- a franchise switch repaints the colors before it announces itself, so the tabs may still belong
  -- to the other world: they are gathered again, from the first slot, whenever the style changed
  local layout = world.layout()
  local atlas = layout == "atlas"
  local full = atlas
    and vim.api.nvim_win_get_width(state.win) >= 76
    and vim.api.nvim_win_get_height(state.win) >= 22
  if state.style ~= style() or (state.campaign or false) ~= full then
    state.filter, state.picking = nil, nil
    state.tab, state.focus, state.menu = 1, "items", nil
    state.cursor, state.offset =
      { items = 1, chest = 1, quest = 1 }, { items = 0, chest = 0, quest = 0 }
    reload = true
  end
  if reload then
    local before = state.tabs and state.tabs[state.tab]
    local held = before and before.items[state.cursor.items]
    state.photo = nil
    state.style = style()
    state.campaign = full
    if full then
      if
        state.landing
        and (
          not state.snapshot
          or not vim.deep_equal(state.snapshot.paths, require("yggdrasil.repos").list(12))
        )
      then
        local owner = state
        state.snapshot = require("yggdrasil.campaign.overview").load(function()
          if state == owner and state.landing then
            M.refresh(true)
          end
        end)
      end
      state.tabs, state.chest = items.atlas_tabs(state.landing and state.snapshot or nil)
      local queue = package.loaded["yggdrasil.queue"]
      if queue and queue.enabled() then
        state.tabs[1].missing = queue.missing()
        filters.apply(state.tabs[1], state.filter, state.picking)
      end
    else
      state.tabs, state.chest = items.tabs(state.style)
    end
    local tab = state.tabs[state.tab]
    if held and held.id and tab then
      state.cursor.items =
        require("yggdrasil.hud.actions.today").place_of(tab.items, held.id, state.cursor.items)
    end
    state.stats = nil
  end
  state.tab = math.min(state.tab, #state.tabs)
  if not full and not state.stats then
    state.stats = model.stats()
  end
  local changed_layout = state.atlas ~= full
  if changed_layout then
    life.stop_entrance()
    state.cascade = nil
    if state.ambient then
      state.ambient:stop()
      state.ambient = nil
    end
    state.atlas = full
    vim.b[state.buf].yggdrasil_atlas = full
    local hub = require("yggdrasil.hub")
    if full then
      hub.stop()
    else
      hub.start(state.buf)
      state.ambient = life.start_ambient(current)
    end
    life.define_highlights()
  end
  local data = model.build(state, M.selected, atlas)
  local renderer = view()
  local face_file
  if full then
    renderer = require("yggdrasil.hud.views.atlas")
    if state.landing then
      data.overview = state.snapshot.summary
      data.reaction =
        require("yggdrasil.campaign.overview").reaction(state.snapshot.memory, data.character)
    end
    local recent = reactions[data.character]
    local face = "neutral"
    if recent and vim.uv.now() - recent.at < 300000 then
      face = recent.face
      data.reaction = recent.line
    end
    if vim.g.yggdrasil_avatars ~= false then
      local key = (data.character or "") .. "/" .. face
      if reload or not state.avatar or key ~= state.avatar.key then
        local path = require("yggdrasil.voice.avatar").file(data.character, face)
        local drawable = path
          and vim.fn.filereadable(path) == 1
          and (
            vim.fn.executable("chafa") == 1
            or require("yggdrasil.terminal").can_draw(path)
            or require("yggdrasil.terminal").awaiting_images()
          )
        state.avatar = { key = key, file = drawable and path or nil }
      end
      face_file = state.avatar.file
    end
    if face_file then
      data.face = face
      if not state.bond or state.bond.hero ~= data.character or reload then
        state.bond = { hero = data.character, stage = require("yggdrasil.approval").stage() }
      end
      data.bond = state.bond.stage
    end
  end
  local drawn = frame_vertically(renderer.render(data), data.height)
  state.grids, state.anchors, state.hits = drawn.grids, drawn.anchors, drawn.hits
  dim_the_room(drawn.anchors.tree ~= nil and drawn.anchors.tree.scene == true)
  for focus, grid in pairs(drawn.grids) do
    state.offset[focus] = grid.offset
  end
  if state.cascade then
    paint.draw(state, actions.cascade(drawn.lines, drawn.marks, state.cascade))
  else
    paint.draw(state, drawn.lines, drawn.marks)
  end
  place_cursor(drawn.lines, drawn.cursor)
  if changed_layout and full then
    life.entrance(current, M.refresh)
  end
  life.draw_scanlines(state)
  local face = drawn.anchors.face
  local images = require("yggdrasil.voice.motion.player")
  if
    face
    and face_file
    and not portrait_hidden
    and (not state.cascade or state.cascade > face.row)
  then
    images.show(state.win, face_file, face, "hud_face", { hero = data.character })
  else
    images.close("hud_face")
  end
  if drawn.anchors.tree then
    require("yggdrasil.hud.tree").show(state.buf, drawn.anchors.tree, reload)
  else
    require("yggdrasil.hud.tree").close()
  end
  local portrait = drawn.anchors.portrait
  if portrait and not portrait_hidden then
    -- while the HUD unveils itself the champion waits for the front to reach their row
    if not state.cascade or state.cascade > portrait.row then
      require("yggdrasil.hud.portrait").show(state.win, state.photo.file, portrait)
    end
  else
    require("yggdrasil.hud.portrait").close()
  end
end

-- moving around --------------------------------------------------------------------------

local function focused_items()
  if state.focus == "chest" then
    return state.chest and state.chest.items or {}
  end
  if state.focus == "quest" then
    return state.quest or {}
  end
  return state.tabs[state.tab].items
end

--- The item under the cursor, in whichever pane has the focus.
---@return table|nil
function M.selected()
  return focused_items()[state.cursor[state.focus] or 1]
end

local function selected()
  return M.selected()
end

-- j off the bottom of the slots walks down into the quest, k off its top climbs back
local function cross_into_quest(direction)
  local quest = state.grids.quest
  if direction == "j" and state.focus ~= "quest" and quest and quest.count > 0 then
    state.focus, state.cursor.quest = "quest", 1
    return true
  end
  if direction == "k" and state.focus == "quest" then
    state.focus = "items"
    return true
  end
  return false
end

local function cross_panes(direction)
  if cross_into_quest(direction) then
    return true
  end
  if not state.chest or state.focus == "quest" then
    return false
  end
  if direction == "l" and state.focus == "items" and #state.chest.items > 0 then
    state.focus = "chest"
    return true
  end
  if direction == "h" and state.focus == "chest" then
    state.focus = "items"
    return true
  end
  return false
end

local function move_menu(direction)
  if direction ~= "j" and direction ~= "k" then
    return
  end
  state.menu.index =
    actions.cycle(state.menu.index, #state.menu.entries, direction == "j" and 1 or -1)
end

-- true while the last thing done on the HUD was using an item, so the HUD leaving because of it
-- does not cut the item's sound with the close one
local left_by_use = false

-- plays the HUD's own sound for a moment, or the fallback in a world that has none for it
local function sound(event, fallback)
  left_by_use = false
  require("yggdrasil.sound").play_first({ event, fallback })
end

-- how long the glint takes to run along the Roundtable's selected frame
local GLINT_MS = 300

-- the new selection settles in on yggdrasil/motion's clock: its description types itself in and, on the
-- Roundtable, a glint runs along its frame. Whole at once while motion is stilled, and each frame
-- redraws only when another character landed or the glint moved a cell
local settling
local function settle_selection()
  if settling then
    settling:stop()
  end
  if state.atlas then
    state.typed, state.glint = nil, nil
    return M.refresh()
  end
  local item = M.selected()
  local length = item and vim.fn.strchars(item.desc or "") or 0
  local typing = actions.typing_ms(length)
  local glints = style() == "roundtable" and state.focus == "items"
  local duration = math.max(typing, glints and GLINT_MS or 0)
  local shown = state
  if duration == 0 or not require("yggdrasil.motion").enabled() then
    state.typed, state.glint = nil, nil
    return M.refresh()
  end
  settling = require("yggdrasil.motion").tween({
    duration = duration,
    easing = "linear",
    frame_ms = 32,
    on_frame = function(_, raw)
      if state ~= shown then
        return
      end
      local elapsed = raw * duration
      local typed = elapsed < typing and math.floor(elapsed / typing * length) or nil
      local glint = glints and elapsed < GLINT_MS and math.floor(elapsed / GLINT_MS * 18) / 18
        or nil
      if typed == state.typed and glint == state.glint and raw > 0 then
        return
      end
      state.typed, state.glint = typed, glint
      M.refresh()
    end,
  })
end

-- the next slot in that direction: through the attaché case's cells, or the plain grid
local function next_slot(grid, direction)
  local index = state.cursor[state.focus] or 1
  if grid.case then
    return actions.case_move(grid.case, index, direction)
  end
  return actions.grid_move(index, grid.count, grid.columns, direction)
end

local function move(direction)
  if state.menu then
    move_menu(direction)
    sound("hud_move")
    return M.refresh()
  end
  local grid = state.grids[state.focus]
  local next_index = grid and next_slot(grid, direction)
  if next_index then
    state.cursor[state.focus] = next_index
  elseif not cross_panes(direction) then
    return
  end
  sound("hud_move")
  settle_selection()
  life.pulse_selection(state.atlas)
end

local function open_tab(index)
  state.tab = index
  state.focus, state.menu = "items", nil
  state.cursor.items, state.offset.items = 1, 0
  local character = require("yggdrasil.themes").current().character
  local reactions_by_tab =
    { "happy", "thinking", "sleepy", "smug", "affectionate", "surprised", "thinking", "proud" }
  set_face({ character = character, face = reactions_by_tab[state.tab] or "neutral" })
  sound("hud_tab", "hud_move")
  settle_selection()
  life.pulse_tab(state.atlas)
end

local function switch_tab(step)
  open_tab(actions.cycle(state.tab, #state.tabs, step))
end

-- using items ----------------------------------------------------------------------------

-- where the selected slot sits on screen, so a float can open beside it instead of over it
local function selection_on_screen()
  if not valid() then
    return nil
  end
  return floats.cursor_on_screen(state.win, state.buf)
end

local function filter_home(group, picking)
  local home = state.tabs[1]
  if state.tab ~= 1 or not home.original or state.menu then
    return
  end
  state.filter, state.picking = group, picking
  filters.apply(home, group, picking)
  life.pulse_filter()
  state.focus, state.cursor.items, state.offset.items = "items", 1, 0
  M.refresh()
end

local function use(item)
  if item and item.filter then
    return filter_home(item.filter)
  end
  if not item or not item.use then
    return
  end
  state.menu = nil
  require("yggdrasil.sound").play_first(actions.use_sounds(item))
  left_by_use = true
  floats.toast(item)
  item.use()
  vim.schedule(function()
    M.refresh(true)
  end)
end

local preview = require("yggdrasil.hud.preview")
local function inspect(item, action)
  if not item or not item[action] then
    return
  end
  sound("hud_" .. action, "hud_select")
  local owner, win = state, vim.api.nvim_get_current_win()
  preview.show(item[action](), function(lines)
    if
      not state
      or state ~= owner
      or vim.api.nvim_get_current_win() ~= win
      or M.selected() ~= item
    then
      return
    end
    if action == "check" and style() == "inventory" then
      local head = floats.file_head(item.path)
      if #head > 0 then
        vim.list_extend(lines, { "", ("─"):rep(20), "" })
        vim.list_extend(lines, head)
      end
      return floats.show_reader(item.name, lines, function()
        sound("hud_page", "hud_move")
      end)
    end
    floats.show_details(item.name, lines, selection_on_screen())
  end)
end
local function check(item)
  inspect(item, "check")
end
local function combine(item)
  inspect(item, "combine")
end

local COMMANDS = {
  {
    label = "EQUIP",
    run = use,
    ready = function(item)
      return item.use ~= nil
    end,
  },
  {
    label = "CHECK",
    run = check,
    ready = function(item)
      return item.check ~= nil
    end,
  },
  {
    label = "COMBN",
    run = combine,
    ready = function(item)
      return item.combine ~= nil
    end,
  },
}

-- Resident Evil asks what to do with the item first, the Lands Between simply use it
local function confirm()
  local item = selected()
  if item and item.filter then
    return filter_home(item.filter)
  end
  if not item then
    return
  end
  if style() ~= "inventory" then
    return use(item)
  end
  if not state.menu then
    sound("hud_menu", "hud_select")
    local entries = vim.tbl_map(function(command)
      return { label = command.label, enabled = command.ready(item) }
    end, COMMANDS)
    state.menu = { index = 1, entries = entries }
    return M.refresh()
  end
  local command = COMMANDS[state.menu.index]
  state.menu = nil
  if command.ready(item) then
    command.run(item)
  else
    sound("hud_back")
  end
  M.refresh()
end

local function escape()
  if state.tab == 1 and state.filter and not state.picking and not state.menu then
    return filter_home(nil)
  end
  if state.tab == 1 and state.picking and not state.menu then
    return filter_home(state.filter)
  end
  if state.menu then
    state.menu = nil
    sound("hud_back")
    M.refresh()
  end
end

-- the mouse: a click selects, a second one on the same row uses it, so a stray click never starts
-- anything. Clicks outside the HUD go through to nvim

-- whether the mouse is over the HUD's text, and what is under it
local function under_mouse()
  local mouse = vim.fn.getmousepos()
  if not state or mouse.winid ~= state.win or mouse.line == 0 then
    return false
  end
  local col = mouse.wincol - 1 - vim.fn.getwininfo(state.win)[1].textoff
  return true, actions.hit_at(state.hits, mouse.line - 1, col)
end

local function click(hit)
  if hit.filter then
    return filter_home(hit.filter ~= state.filter and hit.filter or nil)
  end
  if hit.tab then
    return hit.tab ~= state.tab and open_tab(hit.tab)
  end
  if state.focus == hit.focus and state.cursor[hit.focus] == hit.index then
    return
  end
  state.focus, state.cursor[hit.focus] = hit.focus, hit.index
  sound("hud_move")
  settle_selection()
  life.pulse_selection(state.atlas)
end

-- the first click already chose the row, so one that moved since is chosen again instead of used
local function double_click(hit)
  if hit.focus and state.focus == hit.focus and state.cursor[hit.focus] == hit.index then
    return use(selected())
  end
  click(hit)
end

-- the wheel walks the list it is over, without leaving it
local function scroll(hit, direction)
  local grid = hit.focus and state.grids[hit.focus]
  if not grid then
    return
  end
  state.focus = hit.focus
  local index = actions.grid_move(state.cursor[hit.focus] or 1, grid.count, grid.columns, direction)
  if index then
    state.cursor[hit.focus] = index
    M.refresh()
  end
end

---@param key string handed back to nvim when the mouse is elsewhere
---@param act fun(hit: table)|nil nil swallows the key over the HUD
local function on_mouse(key, act)
  return function()
    local over, hit = under_mouse()
    if not over then
      return key
    end
    if act and hit then
      vim.schedule(function()
        if valid() then
          act(hit)
        end
      end)
    end
    return ""
  end
end

-- direct keys: a hub key uses its action from anywhere, digits open the chest's projects
local function use_key(key)
  for _, tab in ipairs(state.tabs) do
    for _, item in ipairs(tab.items) do
      if item.key == key and item.use then
        return use(item)
      end
    end
  end
  for _, item in ipairs(state.chest and state.chest.items or {}) do
    if item.key == key then
      return use(item)
    end
  end
  -- Atlas leaves the tools tab out, but its direct keys should remain usable.
  if state.atlas then
    for _, item in ipairs(items.actions()) do
      if item.key == key then
        return use(item)
      end
    end
  end
end

local function map_keys(buf)
  local function map(lhs, fn)
    vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true, silent = true })
  end
  for direction, aliases in pairs({
    h = { "h", "<Left>" },
    j = { "j", "<Down>" },
    k = { "k", "<Up>" },
    l = { "l", "<Right>" },
  }) do
    for _, lhs in ipairs(aliases) do
      map(lhs, function()
        move(direction)
      end)
    end
  end
  map("{", function()
    filter_home(filters.cycle(state.filter, -1))
  end)
  map("}", function()
    filter_home(filters.cycle(state.filter, 1))
  end)
  map("F", function()
    filter_home(state.filter, not state.picking)
  end)
  map("0", function()
    filter_home(nil)
  end)
  map("/", function()
    local queue = package.loaded["yggdrasil.queue"]
    if queue and queue.enabled() then
      queue.search()
    end
  end)
  map("?", function()
    require("yggdrasil.palette").open(state.atlas)
  end)
  map("<Tab>", function()
    switch_tab(1)
  end)
  map("<S-Tab>", function()
    switch_tab(-1)
  end)
  map("]", function()
    switch_tab(1)
  end)
  map("[", function()
    switch_tab(-1)
  end)
  for key, act in pairs({
    ["<LeftMouse>"] = click,
    ["<2-LeftMouse>"] = double_click,
    ["<ScrollWheelDown>"] = function(hit)
      scroll(hit, "j")
    end,
    ["<ScrollWheelUp>"] = function(hit)
      scroll(hit, "k")
    end,
  }) do
    vim.keymap.set("n", key, on_mouse(key, act), { buffer = buf, expr = true, silent = true })
  end
  -- a fast hand's third click, never a visual selection over the HUD
  for _, key in ipairs({ "<3-LeftMouse>", "<4-LeftMouse>", "<LeftDrag>" }) do
    vim.keymap.set("n", key, on_mouse(key), { buffer = buf, expr = true, silent = true })
  end
  map("<CR>", confirm)
  map("<Esc>", escape)
  map("K", function()
    check(selected())
  end)
  map("C", function()
    combine(selected())
  end)
  for _, key in
    ipairs(require("yggdrasil.hud.actions").direct_keys(require("yggdrasil.hud.keys").every()))
  do
    map(key, function()
      use_key(key)
    end)
  end
end

-- lifecycle ------------------------------------------------------------------------------

-- the mini player's bar moves on its own, so it is looked at every few seconds and the HUD redraws
-- only when another cell of the bar filled
local PLAYER_CHECK_MS = 3000
local PLAYER_CELLS = require("yggdrasil.hud.views.parts").PLAYER_BAR - 1
local function follow_player()
  local shown, last
  shown = state
  return require("yggdrasil.motion").loop({
    interval = PLAYER_CHECK_MS,
    on_tick = function()
      if state ~= shown then
        return false
      end
      local music = model.now_playing()
      local seen = music
          and table.concat({
            music.title,
            tostring(music.playing),
            tostring(actions.bar_fill(music.elapsed, music.duration, PLAYER_CELLS)),
          }, "|")
        or ""
      if last and seen ~= last then
        M.refresh()
      end
      last = seen
    end,
  })
end

local function cleanup()
  if not state then
    return
  end
  life.stop_entrance()
  if state.player then
    state.player:stop()
  end
  if state.ambient then
    state.ambient:stop()
  end
  require("yggdrasil.voice.motion.player").close("hud_face")
  require("yggdrasil.hud.portrait").close()
  require("yggdrasil.hud.tree").close()
  require("yggdrasil.hub").stop()
  last_place = not state.campaign
      and { style = state.style, tab = state.tab, cursor = state.cursor }
    or nil
  preview.clear()
  state = nil
end

local function watch(buf)
  local group = vim.api.nvim_create_augroup("yggdrasil_hud_buffer", { clear = true })
  vim.api.nvim_create_autocmd("BufWipeout", { group = group, buffer = buf, callback = cleanup })
  vim.api.nvim_create_autocmd("BufWinLeave", {
    group = group,
    buffer = buf,
    callback = function()
      require("yggdrasil.hud.portrait").close()
      require("yggdrasil.voice.motion.player").close("hud_face")
      -- quitting nvim is not closing the inventory, and an item that took you away already sounded
      if vim.v.exiting == vim.NIL and not left_by_use then
        sound("hud_close")
      end
      left_by_use = false
    end,
  })
  vim.api.nvim_create_autocmd("BufWinEnter", {
    group = group,
    buffer = buf,
    callback = function()
      M.refresh()
    end,
  })
  -- a split or the zoom shows the same buffer in another window, the layout and the portrait go with the cursor
  vim.api.nvim_create_autocmd("WinEnter", {
    group = group,
    buffer = buf,
    callback = function()
      local win = vim.api.nvim_get_current_win()
      if state and actions.follows(state.win, state.buf, win, vim.api.nvim_win_get_buf(win)) then
        window.dress(win)
        M.refresh()
      end
    end,
  })
  vim.api.nvim_create_autocmd("TabEnter", {
    group = group,
    callback = vim.schedule_wrap(function()
      if not valid() then
        return
      end
      if in_another_tab() then
        M.refresh()
      elseif state.outdated then
        state.outdated = nil
        M.refresh(true)
      end
    end),
  })
  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
    group = group,
    callback = function()
      M.refresh()
    end,
  })
  -- the window the HUD was drawn in now shows something else or is closing, so the HUD and its
  -- portrait move to the window still showing it once the layout settles
  vim.api.nvim_create_autocmd({ "BufWinEnter", "WinClosed" }, {
    group = group,
    callback = function()
      vim.schedule(function()
        local still_there = state
          and vim.api.nvim_win_is_valid(state.win)
          and vim.api.nvim_win_get_buf(state.win) == state.buf
        if state and not still_there then
          M.refresh()
        end
      end)
    end,
  })
end

--- Hides the champion's portrait while something else is drawn over the HUD, and brings it back.
---@param hidden boolean
function M.hide_portrait(hidden)
  portrait_hidden = hidden
  if valid() then
    M.refresh()
  end
end

--- Opens the HUD in the current window, or the regular window under a focused float.
function M.open(global)
  local landing = global == true or not require("yggdrasil.repos").root()
  if valid() then
    if global == true or state.landing ~= landing then
      state.tab, state.focus, state.cursor.items, state.offset.items = 1, "items", 1, 0
    end
    state.landing, state.snapshot = landing, nil
    vim.api.nvim_set_current_win(state.win)
    return M.refresh(true)
  end
  cleanup()
  local win = window.regular()
  if win ~= vim.api.nvim_get_current_win() then
    vim.api.nvim_set_current_win(win)
  end
  local replaced = vim.api.nvim_win_get_buf(win)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.api.nvim_win_set_buf(win, buf)
  window.wipe_blank_start(replaced)
  vim.bo[buf].filetype = "yggdrasil_hud"
  window.dress(0)
  local tab, cursor = actions.resume_place(last_place, style())
  state = {
    buf = buf,
    landing = landing,
    win = vim.api.nvim_get_current_win(),
    style = style(),
    tab = tab,
    focus = "items",
    cursor = cursor,
    offset = { items = 0, chest = 0, quest = 0 },
    grids = {},
    anchors = {},
  }
  map_keys(buf)
  watch(buf)
  sound("hud_open")
  M.refresh(true)
  if not state.atlas then
    life.entrance(current, M.refresh)
  end
  state.player = follow_player()
end

-- an empty start, no files and nothing piped in, opens the HUD instead of a blank buffer
local function open_on_start()
  if stdin_given or vim.fn.argc() > 0 then
    return
  end
  local buf = vim.api.nvim_get_current_buf()
  if vim.api.nvim_buf_get_name(buf) ~= "" or vim.api.nvim_buf_line_count(buf) > 1 then
    return
  end
  M.open(true)
end

function M.setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_hud", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilReaction",
    callback = function(ev)
      set_face(ev.data)
      if valid() then
        vim.schedule(function()
          M.refresh()
        end)
      end
    end,
  })
  vim.api.nvim_create_user_command("YggHUD", function(cmd)
    if cmd.args == "global" then
      world.layout("atlas")
      return M.open(true)
    elseif cmd.args == "classic" or cmd.args == "atlas" then
      world.layout(cmd.args)
    elseif cmd.args ~= "" then
      return vim.notify(
        "Use :YggHUD atlas, global or classic",
        vim.log.levels.INFO,
        { title = "HUD" }
      )
    end
    M.open()
  end, {
    nargs = "?",
    complete = function()
      return { "atlas", "global", "classic" }
    end,
    desc = "Open or switch HUD layout",
  })
  vim.api.nvim_create_autocmd("StdinReadPre", {
    group = group,
    callback = function()
      stdin_given = true
    end,
  })
  vim.api.nvim_create_autocmd("VimEnter", { group = group, callback = open_on_start })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      if state and state.landing and require("yggdrasil.repos").root() then
        state.landing, state.snapshot = false, nil
        vim.schedule(function()
          M.refresh(true)
        end)
      end
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function()
      life.define_highlights()
      M.refresh()
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilFranchise",
    callback = function()
      if not valid() then
        return
      end
      life.define_highlights()
      M.refresh(true)
    end,
  })
  -- a new song, or the same one paused, shows on the mini player right away
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilMusicChanged",
    callback = function()
      M.refresh()
    end,
  })
  -- a module whose Today item changed (a review requested, CI finished) asks for the tabs again
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilTodayChanged",
    callback = function()
      M.refresh(true)
    end,
  })
  vim.api.nvim_create_user_command("Hud", M.open, { desc = "Open the inventory HUD" })
  vim.api.nvim_create_user_command("Portrait", function(cmd)
    require("yggdrasil.hud.photos").command(cmd.args)
  end, {
    nargs = "?",
    complete = function()
      return { "daily" }
    end,
    desc = "Choose the region's photo in the HUD",
  })
end

return M
