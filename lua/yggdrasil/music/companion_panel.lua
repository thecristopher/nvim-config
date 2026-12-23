-- A separate portrait slot keeps the album and dialogue images intact.
local actions = require("yggdrasil.music.actions.companion")
local portrait = require("yggdrasil.hud.portrait")
local layout = require("yggdrasil.music.actions.companion_layout")
local frame = require("yggdrasil.music.frame")
local api = vim.api
local M = {}
local slot = "music_companion"
local active

local function label(song)
  return song and (song.artist .. " · " .. song.title):gsub("[\r\n]", " ") or "Nothing playing"
end

local ns = api.nvim_create_namespace("YggMusicCompanion")
local beats =
  { "▂▄▆▃", "▃▆▅▂", "▅▇▃▁", "▆▄▂▃", "▄▂▃▅", "▂▃▅▄" }

local function meter(view, position)
  if view.beat then
    view.beat:stop()
    view.beat = nil
  end
  if not position then
    return
  end
  local mark
  view.beat = require("yggdrasil.motion").loop({
    interval = 150,
    on_tick = function(ms)
      if active ~= view or not api.nvim_buf_is_valid(view.buf) then
        return false
      end
      local glyph = beats[math.floor(ms / 150) % #beats + 1]
      mark = api.nvim_buf_set_extmark(view.buf, ns, position.row, position.col, {
        id = mark,
        virt_text = { { glyph, "YggMusicEqHigh" } },
        virt_text_pos = "overlay",
      })
    end,
  })
end

local function paint(view, page)
  local buf = view.buf
  vim.bo[buf].modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, page.lines)
  vim.bo[buf].modifiable = false
  api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for _, mark in ipairs(page.marks) do
    api.nvim_buf_set_extmark(
      buf,
      ns,
      mark.row,
      mark.col,
      { end_col = mark.stop, hl_group = mark.group }
    )
  end
  vim.wo[view.win].cursorline = #view.rows > 0
  api.nvim_win_set_cursor(view.win, { page.cursor, 0 })
  meter(view, page.meter)
end

local function render(view)
  if active ~= view or not api.nvim_win_is_valid(view.win) then
    return
  end
  local width = api.nvim_win_get_width(view.win)
  local height = math.max(1, math.min(18, vim.o.lines - 5))
  local quote, face = actions.reaction(view.role, view.list, view.track)
  local file = width >= 58
    and height >= 13
    and require("yggdrasil.voice.avatar").available(view.role.name, face)
  local dialogue = vim.g.yggdrasil_voice ~= false and quote or nil
  local page = layout.build(view, width, height, file or nil, dialogue)
  local size =
    require("yggdrasil.ui.panel").geometry(vim.o.columns, vim.o.lines, width, #page.lines)
  if size.height ~= api.nvim_win_get_height(view.win) then
    api.nvim_win_set_config(view.win, size)
  end
  paint(view, page)
  if not file or not page.box then
    return portrait.close(slot)
  end
  portrait.show(view.win, file, frame.anchor(view.win, page.box), slot)
end

local function refresh(view, selected)
  if active ~= view then
    return
  end
  view.track, view.source = require("yggdrasil.music").now_playing()
  view.list = view.read(view.role.key)
  view.rows = actions.rows(view.list)
  view.busy = view.running and view.running(view.role.key)
  if selected then
    for i, row in ipairs(view.rows) do
      if row.id == selected then
        view.index = i
        break
      end
    end
  end
  view.index = math.max(1, math.min(view.index, #view.rows))
  render(view)
end

local function bindings(view)
  local function move(step)
    if #view.rows == 0 then
      return
    end
    view.index = math.max(1, math.min(#view.rows, view.index + step))
    render(view)
  end
  local function change(action, track)
    if not track then
      return vim.notify("Choose a song first")
    end
    view.edit(view.role.key, action, track, function()
      refresh(view, actions.key(track))
      if active == view then
        frame.focus(view.win)
      end
    end)
  end
  return {
    ["<Down>"] = function()
      move(1)
    end,
    ["<Up>"] = function()
      move(-1)
    end,
    j = function()
      move(1)
    end,
    k = function()
      move(-1)
    end,
    a = function()
      change("add", view.track)
    end,
    o = function()
      change("share", view.track)
    end,
    S = function()
      view.sync(view.role.key, false, true)
      refresh(view)
    end,
    P = function()
      view.sync(view.role.key, true, true)
    end,
    d = function()
      local item = view.rows[view.index]
      if not item then
        return
      end
      if
        vim.fn.confirm(
          "Remove " .. label(item.song) .. " and its memories locally?",
          "&Remove\n&Cancel",
          2
        ) == 1
      then
        change("remove", item.song)
      end
    end,
    ["<CR>"] = function()
      local item = view.rows[view.index]
      if not item then
        return
      end
      if not view.source then
        return vim.notify("Load a song in your player first")
      end
      require("yggdrasil.music.service").run("play", item.song, view.source)
    end,
  }
end

local function watch(view)
  api.nvim_create_autocmd("BufWipeout", {
    buffer = view.buf,
    once = true,
    callback = function()
      if view.beat then
        view.beat:stop()
      end
      if active == view then
        active = nil
        portrait.close(slot)
      end
      api.nvim_del_augroup_by_id(view.group)
    end,
  })
  api.nvim_create_autocmd("User", {
    group = view.group,
    pattern = { "YggdrasilMusicChanged", "YggdrasilMusicMemory", "YggdrasilMusicPortrait" },
    callback = function()
      local row = view.rows[view.index]
      refresh(view, row and row.id)
    end,
  })
  api.nvim_create_autocmd("User", {
    group = view.group,
    pattern = { "YggdrasilRegionSettled", "YggdrasilFranchise", "YggdrasilApprovalStage" },
    callback = function()
      if api.nvim_win_is_valid(view.win) then
        api.nvim_win_close(view.win, true)
      end
    end,
  })
end

--- Display a local playlist and keep selection independent of the active player.
---@param role table
---@param read function
---@param edit function
---@param sync function
---@param running function
function M.open(role, read, edit, sync, running)
  if active and api.nvim_win_is_valid(active.win) then
    api.nvim_win_close(active.win, true)
  end
  local view = { role = role, index = 1, read = read, edit = edit, sync = sync, running = running }
  view.win, view.buf = require("yggdrasil.ui.panel").open({
    title = role.name .. " · Music",
    width = 76,
    height = 18,
    stationary = true,
    lines = { "" },
    footer = "a add  o ours  S sync  P playlist  ↵ play  d remove  q close",
    footer_pos = "center",
    keys = bindings(view),
    on_resize = function()
      render(view)
    end,
  })
  vim.wo[view.win].scrolloff = 0
  active = view
  view.group = api.nvim_create_augroup("YggCompanionPlaylist", { clear = true })
  watch(view)
  refresh(view)
end
return M
