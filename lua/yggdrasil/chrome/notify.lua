-- Notifications dressed as the game's messages: the franchise's word for the level between its
-- ornaments, and the hour it arrived in the corner.
local actions = require("yggdrasil.chrome.actions")

local M = {}

local url_ns = vim.api.nvim_create_namespace("yggdrasil_notify_urls")

local function skin_icons()
  return require("yggdrasil.skin").current().icons
end

local function surface_lines(lines, caption, ctx, level)
  local surface = require("yggdrasil.skin").presentation().surface
  if not surface or vim.o.columns < 40 or vim.o.lines < 12 then
    return lines
  end
  local actions_surface = require("yggdrasil.chrome.actions.surface")
  local maximum = ctx.notifier and ctx.notifier.opts.width.max or 0.4
  local width = actions_surface.width(lines, caption, vim.o.columns, maximum)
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
  ctx.opts.title[1][2] = semantic
  if ctx.opts.footer then
    ctx.opts.footer[1][2] = "YggSurfaceFooter"
  end
  return actions_surface.lines(lines, caption, width, surface), surface, width
end

---A snacks.notifier style.
---@param buf integer
---@param notif table snacks.notifier.Notif
---@param ctx table snacks.notifier.ctx
function M.style(buf, notif, ctx)
  local chrome = require("yggdrasil.skin").chrome()
  local title = actions.notify_title(notif.title, notif.level, chrome)
  local icon = require("yggdrasil.skin").icon(actions.level_name(notif.level), notif.icon)
  local label = vim.trim(icon .. " " .. title)
  ctx.opts.title = { { " " .. require("yggdrasil.skin").title(label) .. " ", ctx.hl.title } }
  local presentation = require("yggdrasil.skin").presentation().notify
  ctx.opts.title_pos = presentation.title_pos
  ctx.opts.border = require("yggdrasil.skin").border()
  local level = actions.level_name(notif.level)
  local has_surface = require("yggdrasil.skin").presentation().surface
    and vim.o.columns >= 40
    and vim.o.lines >= 12
  local footer =
    actions.notify_footer(level, notif.added, has_surface and "" or presentation.caption)
  ctx.opts.footer = nil
  if footer ~= "" then
    ctx.opts.footer = { { " " .. footer .. " ", ctx.hl.footer } }
    ctx.opts.footer_pos = "right"
  end
  local lines = vim.split(notif.msg, "\n")
  require("yggdrasil.chrome.surface").clear(buf, true)
  local surface, width
  lines, surface, width = surface_lines(lines, presentation.caption, ctx, level)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if surface and width then
    require("yggdrasil.chrome.surface").decorate(buf, surface, width)
  end
  -- yggdrasil/links hides the notification whose link was clicked
  vim.b[buf].yggdrasil_notif_id = notif.id
  M.link_urls(buf, lines)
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
--- each entry under the franchise's word for its level, the same one its popup wore. Pressed again
--- from inside the history, it closes it.
function M.show_history()
  if vim.bo.filetype == "snacks_notif_history" then
    return vim.cmd("close")
  end
  local chrome = require("yggdrasil.skin").chrome()
  local lines, marks =
    actions.history_lines(Snacks.notifier.get_history({ reverse = true }), chrome, skin_icons())
  local win = Snacks.win({
    style = "notification_history",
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
