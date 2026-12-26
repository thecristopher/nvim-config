-- Notifications in the character's frame: what the notice is about in the title, the message, and a line
-- under it that burns down until it leaves. A repeat counts up in the popup already on screen.
local actions = require("yggdrasil.chrome.actions")
local notices = require("yggdrasil.chrome.actions.notices")

local M = {}

local url_ns = vim.api.nvim_create_namespace("yggdrasil_notify_urls")
local HISTORY_KEY = "<leader>uN"
local STAY_MS = 3000

-- the notices on screen by what they say, and the line burning under each one
local seen, fuses = {}, {}

-- the notifier that draws them, known since its first popup
local notifier

local function skin_icons()
  return require("yggdrasil.skin").current().icons
end

local function has_surface()
  return require("yggdrasil.skin").presentation().surface ~= nil
    and vim.o.columns >= 40
    and vim.o.lines >= 12
end

-- the character's colors for the frame, the level's own only when something is wrong
local function dress(ctx, level)
  local semantic = ({ error = "YggSurfaceError", warn = "YggSurfaceWarn" })[level]
    or "YggSurfaceInfo"
  ctx.opts.wo = ctx.opts.wo or {}
  ctx.opts.wo.winblend = 0
  ctx.opts.wo.winhighlight = table.concat({
    "Normal:YggSurfaceBody",
    "NormalNC:YggSurfaceBody",
    "FloatBorder:" .. semantic,
    "FloatTitle:" .. semantic,
    "FloatFooter:YggSurfaceFooter",
  }, ",")
  return semantic
end

local function stop_fuse(id)
  if fuses[id] then
    fuses[id]:stop()
    fuses[id] = nil
  end
end

-- the frame's own bottom line is the clock, so it only writes when a cell burns out
local function light_fuse(notif, ctx, group)
  stop_fuse(notif.id)
  ctx.opts.footer, ctx.opts.footer_pos = nil, nil
  local stay = notif.timeout or STAY_MS
  if stay <= 0 or not require("yggdrasil.motion").enabled() then
    return
  end
  local burning
  local function burn(progress)
    local lit, spent = notices.fuse(progress)
    if lit == burning then
      return
    end
    burning = lit
    ctx.opts.footer = { { lit, group }, { spent, "YggSurfaceQuiet" } }
    ctx.opts.footer_pos = "right"
    local win = notif.win and notif.win.win
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_set_config(win, { footer = ctx.opts.footer, footer_pos = "right" })
    end
  end
  fuses[notif.id] = require("yggdrasil.motion").tween({
    duration = stay,
    easing = "linear",
    frame_ms = 100,
    on_frame = burn,
    on_done = function()
      fuses[notif.id] = nil
    end,
  })
end

local function small()
  return notices.small(vim.o.columns, vim.o.lines)
end

-- leaves the first popup alone on a small window, the others come back once it is gone
local function one_at_a_time(sorted)
  local first
  for _, notif in ipairs(notices.passing_first(sorted)) do
    if not first then
      first = notif
    elseif notif.win and notif.shown then
      -- its time counts from when it shows again, and with no row of its own it is drawn again
      notif.shown, notif.layout.top = nil, nil
      notif.win:hide()
    end
  end
  return { first }
end

-- the order belongs to the notifier's own instance, the only way in once it runs
local function adopt(instance)
  if notifier == instance or type(instance) ~= "table" or type(instance.sort) ~= "function" then
    return
  end
  notifier = instance
  local sort = instance.sort
  instance.sort = function(self, notifs, fields)
    local sorted = sort(self, notifs, fields)
    -- the history sorts through here too, always naming its list
    return (notifs == nil and small()) and one_at_a_time(sorted) or sorted
  end
  instance.sorted = nil
end

local function place(height)
  if not (notifier and notifier.opts) then
    return
  end
  notifier.opts.top_down = notices.on_top({
    columns = vim.o.columns,
    lines = vim.o.lines,
    cursor = vim.fn.win_screenpos(0)[1] + vim.fn.winline() - 1,
  }, height)
end

---Whether a notice is on screen or waiting for its turn, for whoever wants to come after them.
---@return boolean
function M.busy()
  return notifier ~= nil and next(notifier.queue or {}) ~= nil
end

---A snacks.notifier style.
---@param buf integer
---@param notif table snacks.notifier.Notif
---@param ctx table snacks.notifier.ctx
function M.style(buf, notif, ctx)
  local skin = require("yggdrasil.skin")
  local level = actions.level_name(notif.level)
  local title = actions.notify_title(notif.title, notif.level, skin.chrome())
  local times = (notif.times or 1) > 1 and ("  ×%d"):format(notif.times) or ""
  local label = vim.trim(skin.icon(level, notif.icon) .. "  " .. title .. times)
  local group = has_surface() and dress(ctx, level) or ctx.hl.title
  ctx.opts.title = { { " " .. label .. " ", group } }
  ctx.opts.title_pos = skin.presentation().notify.title_pos
  ctx.opts.border = skin.border()
  if notif.whole_words then
    ctx.opts.wo = vim.tbl_extend("force", ctx.opts.wo or {}, { linebreak = true })
  end
  adopt(ctx.notifier)
  -- what stays until it ends keeps every line, its last one is a bar or a link
  local limit = small() and notif.timeout ~= 0 and notices.SMALL_LINES or nil
  local lines = notices.brief(vim.split(notif.msg, "\n"), level, HISTORY_KEY, limit)
  -- the frame's two lines go with the text
  place(#lines + 2)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  light_fuse(notif, ctx, group)
  -- yggdrasil/links hides the notification whose link was clicked
  vim.b[buf].yggdrasil_notif_id = notif.id
  M.link_urls(buf, lines)
end

--- Sends a notice through snacks, counted in the popup on screen when it says the same again.
---@param msg string
---@param level string|integer|nil
---@param opts table|nil
---@return string|integer|nil id
function M.send(msg, level, opts)
  opts = vim.tbl_extend("force", {}, opts or {})
  if not opts.id and not opts.replace and opts.timeout ~= false then
    local stay = type(opts.timeout) == "number" and opts.timeout or STAY_MS
    local said = { actions.level_name(level), opts.title or "", vim.trim(tostring(msg)) }
    opts.id, opts.times =
      notices.gather(seen, table.concat(said, "\0"), vim.uv.now(), stay > 0 and stay or STAY_MS)
  end
  return Snacks.notifier.notify(msg, level, opts)
end

--- Takes vim.notify, only where snacks already draws the notifications.
function M.setup()
  -- selene: allow(global_usage)
  local snacks = rawget(_G, "Snacks")
  if snacks and snacks.config and snacks.config.notifier.enabled then
    rawset(vim, "notify", M.send)
  end
  vim.api.nvim_create_autocmd("VimResized", {
    group = vim.api.nvim_create_augroup("yggdrasil_notices", { clear = true }),
    callback = function()
      if notifier then
        notifier.sorted = nil
      end
    end,
  })
end

---Underlines every url in a notification and makes it a link the terminal opens on Cmd+click
---(OSC 8). Ctrl+click opens it through yggdrasil/links.
---@param buf integer notification buffer
---@param lines string[] the lines it shows
function M.link_urls(buf, lines)
  vim.api.nvim_buf_clear_namespace(buf, url_ns, 0, -1)
  for _, mark in ipairs(actions.url_marks(lines)) do
    vim.api.nvim_buf_set_extmark(buf, url_ns, mark.row, mark.first, {
      end_col = mark.last,
      hl_group = "YggLink",
      url = mark.url,
      -- a url is never a word, so it never wears the misspelled undercurl
      spell = false,
    })
  end
end

--- Opens the notification history titled in the franchise's words between the skin's ornaments,
--- each entry under the title its popup wore. Pressed again from inside the history, it closes it.
function M.show_history()
  if vim.bo.filetype == "snacks_notif_history" then
    return vim.cmd("close")
  end
  local chrome = require("yggdrasil.skin").chrome()
  local lines, marks =
    actions.history_lines(Snacks.notifier.get_history({ reverse = true }), chrome, skin_icons())
  local win = Snacks.win({
    style = "notification_history",
    height = math.max(1, math.min(#lines, math.floor(vim.o.lines * 0.6))),
    title = " " .. require("yggdrasil.skin").title(chrome.history or "Notification History") .. " ",
    -- the entries carry their own hour, numbers in the gutter would only repeat the row
    wo = { number = false, relativenumber = false, statuscolumn = "", signcolumn = "no" },
    enter = true,
    show = false,
  })
  local buf = win:open_buf()
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  local ns = vim.api.nvim_create_namespace("yggdrasil_notify_history")
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(
      buf,
      ns,
      mark.row,
      mark.first,
      { end_col = mark.last, hl_group = mark.group }
    )
  end
  win:show()
end

return M
