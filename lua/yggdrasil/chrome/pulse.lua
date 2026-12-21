--- Brief feedback for navigation, undo and diagnostics in source windows.
local M = {}
local api = vim.api
local motion = require("yggdrasil.motion")
local ns = api.nvim_create_namespace("YggEditorPulse")
local function source()
  return vim.bo.buftype == ""
    and not vim.b.bigfile
    and vim.bo.filetype ~= "bigfile"
    and api.nvim_win_get_config(0).relative == ""
    and vim.fn.mode() == "n"
end

--- Keeps detailed diagnostics available for a pause on the line.
---@param diagnostic table
---@return string
function M.compact(diagnostic)
  local message = vim.trim(diagnostic.message or "")
  local first = message:match("^[^\r\n]*") or ""
  if first == message and vim.fn.strchars(first) <= 72 then
    return first
  end
  return vim.fn.strcharpart(first, 0, 71) .. "…"
end

local function details()
  if not source() or vim.fn.pumvisible() == 1 or vim.g.yggdrasil_diagnostic_details == false then
    return
  end
  local row = api.nvim_win_get_cursor(0)[1] - 1
  local list = vim.diagnostic.get(0, { lnum = row })
  if #list == 0 or (#list == 1 and M.compact(list[1]) == vim.trim(list[1].message)) then
    return
  end
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if api.nvim_win_get_config(win).relative ~= "" then
      return
    end
  end
  vim.diagnostic.open_float({
    scope = "line",
    focusable = false,
    border = require("yggdrasil.skin").border(),
    max_width = math.min(84, math.floor(vim.o.columns * 0.72)),
    max_height = 6,
    header = "",
    source = "if_many",
  })
end

local function fade(name, color, amount, ms)
  local p = require("yggdrasil.themes").palette()
  api.nvim_set_hl(
    0,
    name,
    { bg = require("yggdrasil.themes.actions").blend(p[color], p.base, amount) }
  )
  motion.fade_hl(name, { bg = p.base }, { duration = ms })
end

local function line(row, name, color, amount, ms)
  local buf = api.nvim_get_current_buf()
  if row < 1 or row > api.nvim_buf_line_count(buf) then
    return
  end
  local id = api.nvim_buf_set_extmark(buf, ns, row - 1, 0, { line_hl_group = name, priority = 85 })
  fade(name, color, amount, ms)
  vim.defer_fn(function()
    if api.nvim_buf_is_loaded(buf) then
      api.nvim_buf_del_extmark(buf, ns, id)
    end
  end, ms)
end

--- Requires a visible jump and a pause between consecutive landings.
---@param before integer
---@param after integer
---@param elapsed number
---@return boolean
function M.jump(before, after, elapsed)
  return math.abs(after - before) >= 8 and elapsed >= 180
end

local last_win, last_buf, last_row
local landed = -math.huge
local function track()
  local win = api.nvim_get_current_win()
  local buf = api.nvim_get_current_buf()
  local row = api.nvim_win_get_cursor(win)[1]
  local before = last_row
  local same = last_buf == buf and last_win == win
  last_win, last_buf, last_row = win, buf, row
  if not same then
    return
  end
  local now = vim.uv.now()
  if not M.jump(before, row, now - landed) then
    return
  end
  if not source() or not motion.enabled() or vim.fn.reg_executing() ~= "" then
    return
  end
  landed = now
  line(before, "YggDeparture", "lavender", 0.12, 145)
  line(row, "YggLanding", "yellow", 0.22, 210)
end

local function changed(ev)
  if ev.buf ~= api.nvim_get_current_buf() or vim.bo.buftype ~= "" then
    return
  end
  local revision = vim.fn.changenr()
  local previous = vim.b.ygg_revision
  vim.b.ygg_revision = revision
  if ev.event ~= "TextChanged" or not previous or revision >= previous then
    return
  end
  if not source() or not motion.enabled() then
    return
  end
  local first, last = api.nvim_buf_get_mark(0, "["), api.nvim_buf_get_mark(0, "]")
  if first[1] == 0 or last[1] < first[1] then
    return
  end
  if last[1] - first[1] > api.nvim_win_get_height(0) then
    return line(api.nvim_win_get_cursor(0)[1], "YggUndo", "lavender", 0.24, 280)
  end
  fade("YggUndo", "lavender", 0.34, 280)
  vim.hl.range(
    0,
    ns,
    "YggUndo",
    { first[1] - 1, first[2] },
    { last[1] - 1, last[2] },
    { inclusive = true, timeout = 280 }
  )
end

local function diagnostics(ev)
  local count = vim.diagnostic.count(ev.buf)[vim.diagnostic.severity.ERROR] or 0
  local before = vim.b[ev.buf].ygg_errors
  vim.b[ev.buf].ygg_errors = count
  if not before or before == 0 or count ~= 0 or ev.buf ~= api.nvim_get_current_buf() then
    return
  end
  local buf = ev.buf
  vim.defer_fn(function()
    if api.nvim_get_current_buf() ~= buf or not source() or vim.b.ygg_errors ~= 0 then
      return
    end
    if motion.enabled() then
      line(api.nvim_win_get_cursor(0)[1], "YggResolved", "green", 0.21, 320)
    end
    local avatar = package.loaded["yggdrasil.voice.editor_avatar"]
    if avatar then
      avatar.react("proud")
    end
  end, 400)
end

local function search()
  if not source() or not motion.enabled() or vim.v.hlsearch == 0 then
    return
  end
  local p = require("yggdrasil.themes").palette()
  local target = require("yggdrasil.themes.actions").derive(p).search
  api.nvim_set_hl(0, "CurSearch", { fg = p.base, bg = p.text, bold = true })
  motion.fade_hl("CurSearch", { fg = p.base, bg = target, bold = true }, { duration = 220 })
end

--- Installs event driven feedback without polling the cursor.
---@param group integer
function M.setup(group)
  api.nvim_create_autocmd("CmdlineLeave", {
    group = group,
    pattern = { "/", "[?]" },
    callback = function()
      if
        not (vim.v.event --[[@as {abort:boolean}]]).abort
      then
        vim.schedule(search)
      end
    end,
  })
  api.nvim_create_autocmd("CursorMoved", { group = group, callback = track })
  api.nvim_create_autocmd(
    { "BufEnter", "TextChanged", "InsertLeave" },
    { group = group, callback = changed }
  )
  api.nvim_create_autocmd("DiagnosticChanged", { group = group, callback = diagnostics })
  api.nvim_create_autocmd("CursorHold", { group = group, callback = details })
end
return M
