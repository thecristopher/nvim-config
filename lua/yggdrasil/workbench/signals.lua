--- Shows terminal activity and confirmed skill states in the existing statusline.
local M = {}
local api = vim.api
local states = {
  running = "Running",
  waiting_confirmation = "Confirm",
  blocked = "Blocked",
  completed = "Done",
  failed = "Failed",
  cancelled = "Cancelled",
}

local function refresh()
  require("yggdrasil.utils").refresh_statusline()
end

--- Formats only known labels so terminal output never becomes statusline code.
---@param agent string
---@param status string|nil
---@param unread boolean
---@return string
function M.label(agent, status, unread)
  local parts = { agent }
  if states[status] then
    table.insert(parts, states[status])
  end
  if unread then
    table.insert(parts, "↓ new")
  end
  return table.concat(parts, " · ")
end

--- Records the state for the terminal that supplied the validated marker.
---@param buf integer
---@param status string
function M.report(buf, status)
  if not api.nvim_buf_is_valid(buf) or not states[status] then
    return
  end
  vim.b[buf].ygg_skill_state = status
  refresh()
  if status == "running" or status == "waiting_confirmation" then
    return
  end
  vim.defer_fn(function()
    if api.nvim_buf_is_valid(buf) and vim.b[buf].ygg_skill_state == status then
      vim.b[buf].ygg_skill_state = nil
      refresh()
    end
  end, 6000)
end

local function reading(buf)
  return api.nvim_get_current_buf() == buf and vim.fn.line("w$") < api.nvim_buf_line_count(buf)
end

--- Observes repaints only while the user is reading terminal history.
---@param buf integer
---@param name string
function M.attach(buf, name)
  if vim.b[buf].ygg_agent then
    return
  end
  local queued = false
  local attached = api.nvim_buf_attach(buf, false, {
    on_lines = function()
      if queued or api.nvim_get_current_buf() ~= buf or vim.fn.mode() == "t" then
        return
      end
      queued = true
      vim.defer_fn(function()
        queued = false
        if api.nvim_buf_is_valid(buf) and reading(buf) and not vim.b[buf].ygg_unread then
          vim.b[buf].ygg_unread = true
          refresh()
        end
      end, 160)
    end,
  })
  if attached then
    vim.b[buf].ygg_agent = name
  end
end

--- Softens the panel change without resizing the terminal in steps.
---@param codex boolean
function M.transition(codex)
  local motion = require("yggdrasil.motion")
  if not motion.enabled() then
    return
  end
  local p = require("yggdrasil.themes").palette()
  local group = codex and "YggCodexPanel" or "YggClaudePanel"
  local target = { fg = p.text, bg = require("yggdrasil.themes.actions").derive(p).panel }
  local color = codex and p.sky or p.peach
  local background = target.bg
  local tint = require("yggdrasil.themes.actions").blend(color, background, 0.06)
  api.nvim_set_hl(0, group, vim.tbl_extend("force", target, { bg = tint }))
  motion.fade_hl(group, target, { duration = 155 })
end

--- Clears the indicator when the bottom becomes visible.
---@param group integer
function M.setup(group)
  api.nvim_create_autocmd({ "TermEnter", "WinScrolled", "BufEnter" }, {
    group = group,
    callback = function()
      if vim.b.ygg_unread and not reading(api.nvim_get_current_buf()) then
        vim.b.ygg_unread = nil
        refresh()
      end
    end,
  })
end
return M
