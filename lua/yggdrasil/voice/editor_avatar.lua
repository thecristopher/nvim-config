--- Shows silent reactions in unused screen cells.
local M = {}
local api = vim.api
local active
local owner
local last = -math.huge
local pending, previous_face, visited
local slot = "editor_face"
M.duration = 5000
M.expressions = { save = "happy", fail = "worried", pass = "happy", commit = "smug" }
local function close()
  if not active then
    return
  end
  active = nil
  owner = nil
  require("yggdrasil.voice.motion.player").close(slot)
end

-- Float notifications also emit window events. Only changes to the editor's
-- own geometry or viewport invalidate the empty corner we chose.
local function frame(win)
  local view = api.nvim_win_call(win, vim.fn.winsaveview)
  return {
    position = api.nvim_win_get_position(win),
    width = api.nvim_win_get_width(win),
    height = api.nvim_win_get_height(win),
    winbar = vim.fn.getwininfo(win)[1].winbar,
    topline = view.topline,
    topfill = view.topfill,
    leftcol = view.leftcol,
    skipcol = view.skipcol,
  }
end

--- Finds an empty corner inside the text area.
---@param w integer
---@param h integer
---@param empty fun(row:integer,col:integer):boolean
---@return table|nil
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

local function available(win, buf)
  return vim.g.yggdrasil_avatars ~= false
    and vim.g.yggdrasil_glances ~= false
    and win == api.nvim_get_current_win()
    and buf == api.nvim_get_current_buf()
    and vim.bo[buf].buftype == ""
    and not vim.b[buf].bigfile
    and vim.fn.mode() == "n"
    and api.nvim_win_get_config(win).relative == ""
    and vim.fn.pumvisible() == 0
    and #api.nvim_list_uis() > 0
end

--- Gives milestones priority over frequent saves and repeated expressions.
---@param important boolean
---@param repeated boolean
---@return integer
function M.cooldown(important, repeated)
  if important or not repeated then
    return 0
  end
  return M.duration
end

local function placement(win)
  if owner and owner.win == win and vim.deep_equal(owner.frame, frame(win)) then
    return active
  end
  local pos = api.nvim_win_get_position(win)
  local info = vim.fn.getwininfo(win)[1]
  pos[1] = pos[1] + info.winbar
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
  anchor.relative = "editor"
  anchor.row = anchor.row + pos[1]
  anchor.col = anchor.col + pos[2]
  return anchor
end

local function settle(request, hero)
  if owner ~= request then
    return
  end
  if not api.nvim_win_is_valid(request.win) or not require("yggdrasil.motion").enabled() then
    return close()
  end
  local path = require("yggdrasil.voice.avatar").file(hero, "neutral")
  local sheet = path and require("yggdrasil.voice.motion.assets").inspect(path)
  if not path or not sheet or not sheet.ready then
    return close()
  end
  require("yggdrasil.voice.motion.player").show(request.win, path, active, slot, {
    hero = hero,
    sheet = sheet,
  })
end

local function show(win, buf, face, important)
  if
    not available(win, buf) or vim.uv.now() - last < M.cooldown(important, face == previous_face)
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
  local anchor = placement(win)
  if not anchor then
    return
  end
  previous_face = face
  pending = nil
  last = vim.uv.now()
  active = anchor
  owner = { win = win, frame = frame(win) }
  local request = owner
  require("yggdrasil.voice.motion.player").show(win, path, anchor, slot, {
    hero = hero,
    duration = M.duration,
  })
  vim.defer_fn(function()
    settle(request, hero)
  end, M.duration)
end

local faces = {
  YggdrasilTrialFailed = M.expressions.fail,
  YggdrasilTrialPassed = M.expressions.pass,
  YggdrasilCommitted = M.expressions.commit,
  YggdrasilPublished = "proud",
}
local function deliver()
  if not pending then
    return
  end
  if vim.uv.now() > pending.until_ms then
    pending = nil
    return
  end
  if vim.bo.buftype ~= "" then
    return
  end
  if pending.root and vim.fs.root(0, ".git") ~= pending.root then
    return
  end
  show(api.nvim_get_current_win(), api.nvim_get_current_buf(), pending.face, true)
end

--- Waits for free screen space before showing a short silent reaction.
---@param face string
---@param root? string
function M.react(face, root)
  if vim.g.yggdrasil_glances == false or vim.g.yggdrasil_avatars == false then
    return
  end
  pending = { face = face, root = root, until_ms = vim.uv.now() + 10000 }
  local request = pending
  vim.defer_fn(function()
    if pending == request then
      deliver()
    end
  end, 350)
  vim.defer_fn(function()
    if pending == request then
      pending = nil
    end
  end, 10000)
end

local function visit(ev)
  if vim.bo[ev.buf].buftype ~= "" or api.nvim_buf_get_name(ev.buf) == "" then
    return
  end
  local today = os.date("%Y%m%d")
  if visited == today or pending then
    return
  end
  visited = today
  M.react(tonumber(os.date("%H")) < 5 and "sleepy" or "happy")
end

--- Connects editor glances to the existing portrait and dialogue lifecycle.
function M.setup()
  local group = api.nvim_create_augroup("YggdrasilGlance", { clear = true })
  api.nvim_create_autocmd("BufEnter", { group = group, callback = visit })
  visit({ buf = api.nvim_get_current_buf() })
  api.nvim_create_autocmd({ "CursorHold", "InsertLeave", "BufWinEnter" }, {
    group = group,
    callback = function()
      if pending then
        vim.schedule(deliver)
      end
    end,
  })
  api.nvim_create_autocmd("CursorMoved", {
    group = group,
    callback = function()
      if not active then
        return
      end
      local row = vim.fn.screenrow() - 1 - active.row
      local col = vim.fn.screencol() - 1 - active.col
      if row >= 0 and row < active.height and col >= -2 and col < active.width + 2 then
        close()
      end
    end,
  })
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = vim.tbl_keys(faces),
    callback = function(ev)
      M.react(faces[ev.match], ev.data and ev.data.root)
    end,
  })
  api.nvim_create_autocmd({ "BufWritePost", "TextYankPost" }, {
    group = group,
    callback = function(ev)
      if
        vim.g.yggdrasil_glances == false
        or vim.g.yggdrasil_avatars == false
        or vim.bo[ev.buf].buftype ~= ""
      then
        return
      end
      local win, buf = api.nvim_get_current_win(), ev.buf
      local yank = ev.event == "TextYankPost"
      if yank and (vim.v.event.operator ~= "y" or #(vim.v.event.regcontents or {}) < 5) then
        return
      end
      local face = yank and "smug" or M.expressions.save
      if not yank and (vim.diagnostic.count(buf)[vim.diagnostic.severity.ERROR] or 0) > 0 then
        face = "thinking"
      end
      vim.schedule(function()
        if not pending then
          show(win, buf, face, false)
        end
      end)
    end,
  })
  api.nvim_create_autocmd({
    "InsertEnter",
    "TextChanged",
    "WinLeave",
    "BufLeave",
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
  api.nvim_create_autocmd({ "WinScrolled", "WinResized", "VimResized" }, {
    group = group,
    callback = function()
      if
        owner
        and (
          not api.nvim_win_is_valid(owner.win)
          or not vim.deep_equal(owner.frame, frame(owner.win))
        )
      then
        close()
      end
    end,
  })
  api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilReaction", "YggdrasilRegionSettled", "YggdrasilFranchise" },
    callback = function()
      pending = nil
      close()
    end,
  })
end
M.close = close
return M
