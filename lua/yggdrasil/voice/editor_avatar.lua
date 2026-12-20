-- Brief, silent reactions in unused screen cells. No timers run while the editor is idle.
local M = {}
local api = vim.api
local active
local last = -math.huge
local slot = "editor_face"
local function close()
  if not active then
    return
  end
  active = nil
  require("yggdrasil.hud.portrait").close(slot)
end

function M.room(w, h, empty)
  if w < 96 or h < 24 then
    return
  end
  local width, height = 14, 7
  for _, top in ipairs({ h - height - 2, 1 }) do
    local left = w - width - 2
    local free = true
    for y = top, top + height - 1 do
      for x = left, left + width - 1 do
        if not empty(y, x) then
          free = false
          break
        end
      end
      if not free then
        break
      end
    end
    if free then
      return { row = top, col = left, height = height, width = width, zindex = 35 }
    end
  end
end

local function show(win, buf, face)
  if
    active
    or vim.g.yggdrasil_avatars == false
    or vim.g.yggdrasil_glances == false
    or win ~= api.nvim_get_current_win()
    or buf ~= api.nvim_get_current_buf()
    or vim.bo[buf].buftype ~= ""
    or vim.fn.mode() ~= "n"
    or api.nvim_win_get_config(win).relative ~= ""
    or vim.wo[win].winbar ~= ""
    or vim.fn.pumvisible() == 1
    or #api.nvim_list_uis() == 0
    or vim.uv.now() - last < 45000
  then
    return
  end
  local hero = require("yggdrasil.themes").current().character
  local path = require("yggdrasil.voice.avatar").file(hero, face)
  if not path or vim.fn.filereadable(path) == 0 then
    return
  end
  local terminal = require("yggdrasil.terminal")
  if
    terminal.awaiting_images() or not (terminal.can_draw(path) or vim.fn.executable("chafa") == 1)
  then
    return
  end
  local pos = api.nvim_win_get_position(win)
  local cy, cx = vim.fn.screenrow(), vim.fn.screencol()
  local anchor = M.room(
    api.nvim_win_get_width(win),
    api.nvim_win_get_height(win),
    function(row, col)
      local y, x = pos[1] + row + 1, pos[2] + col + 1
      if y == cy and x >= cx - 2 and x <= cx + 2 then
        return false
      end
      return vim.fn.screenstring(y, x) == " "
    end
  )
  if not anchor then
    return
  end
  last = vim.uv.now()
  active = anchor
  require("yggdrasil.hud.portrait").show(win, path, anchor, slot)
  vim.defer_fn(function()
    if active == anchor then
      close()
    end
  end, 2200)
end

function M.setup()
  local group = api.nvim_create_augroup("YggdrasilGlance", { clear = true })
  api.nvim_create_autocmd({ "BufWritePost", "TextYankPost" }, {
    group = group,
    callback = function(ev)
      if
        vim.g.yggdrasil_glances == false
        or vim.g.yggdrasil_avatars == false
        or vim.uv.now() - last < 45000
        or vim.bo[ev.buf].buftype ~= ""
      then
        return
      end
      local win, buf = api.nvim_get_current_win(), ev.buf
      local yank = ev.event == "TextYankPost"
      if yank and (vim.v.event.operator ~= "y" or #(vim.v.event.regcontents or {}) < 5) then
        return
      end
      local face = yank and "smug" or "happy"
      if not yank and (vim.diagnostic.count(buf)[vim.diagnostic.severity.ERROR] or 0) > 0 then
        face = "thinking"
      end
      vim.schedule(function()
        show(win, buf, face)
      end)
    end,
  })
  api.nvim_create_autocmd({
    "CursorMoved",
    "InsertEnter",
    "WinLeave",
    "BufLeave",
    "WinScrolled",
    "VimResized",
    "FocusLost",
    "CmdlineEnter",
  }, {
    group = group,
    callback = function()
      if active then
        close()
      end
    end,
  })
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilReaction", "YggdrasilRegionSettled", "YggdrasilFranchise" },
    callback = function()
      close()
    end,
  })
end
M.close = close
return M
