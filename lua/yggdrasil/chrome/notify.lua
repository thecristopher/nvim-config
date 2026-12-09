-- Notifications dressed as the game's messages: the franchise's word for the level between its
-- ornaments, and the hour it arrived in the corner.
local actions = require("yggdrasil.chrome.actions")

local M = {}

local url_ns = vim.api.nvim_create_namespace("yggdrasil_notify_urls")

local function skin_icons()
  return require("yggdrasil.skin").current().icons
end

---A snacks.notifier style.
---@param buf integer
---@param notif table snacks.notifier.Notif
---@param ctx table snacks.notifier.ctx
function M.style(buf, notif, ctx)
  local chrome = require("yggdrasil.franchise").current().chrome
  local title = actions.notify_title(notif.title, notif.level, chrome)
  local icon = require("yggdrasil.skin").icon(actions.level_name(notif.level), notif.icon)
  local label = vim.trim(icon .. " " .. title)
  ctx.opts.title = { { " " .. require("yggdrasil.skin").title(label) .. " ", ctx.hl.title } }
  ctx.opts.title_pos = "center"
  ctx.opts.footer = { { " " .. os.date("%H:%M", notif.added) .. " ", ctx.hl.footer } }
  ctx.opts.footer_pos = "right"
  local lines = vim.split(notif.msg, "\n")
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  M.link_urls(buf, lines)
end

-- the url under the mouse in a notification, nil when the click missed every url
local function url_under_mouse(buf)
  local mouse = vim.fn.getmousepos()
  local line = vim.api.nvim_buf_get_lines(buf, mouse.line - 1, mouse.line, false)[1]
  return line and require("yggdrasil.links.actions").url_at(line, mouse.column)
end

---Underlines every url in a notification and makes it a link: Cmd+click through the terminal's
---own hyperlinks (OSC 8), Ctrl+click inside nvim, the way terminal links open.
---@param buf integer notification buffer
---@param lines string[] the lines it shows
function M.link_urls(buf, lines)
  vim.api.nvim_buf_clear_namespace(buf, url_ns, 0, -1)
  local marks = actions.url_marks(lines)
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, url_ns, mark.row, mark.first, {
      end_col = mark.last,
      hl_group = "YggLink",
      url = mark.url,
    })
  end
  if #marks == 0 then
    return
  end
  vim.keymap.set("n", "<C-LeftMouse>", function()
    local url = url_under_mouse(buf)
    if url then
      vim.ui.open(url)
    end
  end, { buffer = buf, desc = "Open link under the mouse" })
end

--- Opens the notification history titled in the franchise's words between the skin's ornaments,
--- each entry under the franchise's word for its level, the same one its popup wore. Pressed again
--- from inside the history, it closes it.
function M.show_history()
  if vim.bo.filetype == "snacks_notif_history" then
    return vim.cmd("close")
  end
  local chrome = require("yggdrasil.franchise").current().chrome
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
