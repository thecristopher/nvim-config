-- The card a long turn of Claude's ends on, in a float at the bottom right: the files it touched,
-- the lines, the tools, the helpers and the time, in the franchise's words. It waits a beat for
-- the statusline to report the turn's last lines, then leaves on its own.
local actions = require("yggdrasil.summon.actions.loot")

local M = {}

-- the statusline reports the turn's lines a moment after it ends
M.SETTLE_MS = 1200
M.MAX_FILES = 5

local shown = nil

local function close()
  if shown and vim.api.nvim_win_is_valid(shown) then
    pcall(vim.api.nvim_win_close, shown, true)
  end
  shown = nil
end

local function words()
  local franchise = require("yggdrasil.franchise")
  return franchise.lines("summon")
end

local function open(lines, title, failed)
  close()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].bufhidden = "wipe"
  local width = 0
  for _, line in ipairs(lines) do
    width = math.max(width, vim.api.nvim_strwidth(line))
  end
  width = math.max(width, vim.api.nvim_strwidth(title) + 4)
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, {
    relative = "editor",
    anchor = "SE",
    row = vim.o.lines - 3,
    col = vim.o.columns - 2,
    width = width,
    height = #lines,
    style = "minimal",
    border = require("yggdrasil.skin").border(),
    title = require("yggdrasil.skin").title(title),
    title_pos = "center",
    focusable = false,
    noautocmd = true,
    zindex = 120,
  })
  if not ok then
    return
  end
  shown = win
  vim.wo[win].winhighlight = failed and "FloatBorder:DiagnosticError" or "FloatBorder:FloatBorder"
  vim.defer_fn(function()
    if shown == win then
      close()
    end
  end, actions.SHOW_MS)
end

local function relative(files)
  return vim.tbl_map(function(file)
    return vim.fn.fnamemodify(file, ":~:.")
  end, files)
end

--- Shows the card for the turn that just ended, when it ran long enough to look away.
---@param state table after the Stop
---@param before table the state before it, holding the turn's starting totals
---@param latest fun(): table the same session's state once the statusline settled
function M.on_stop(state, before, latest)
  local summary = state.last_turn
  local summon = require("yggdrasil.summon.actions")
  if not summon.worth_a_card(summary, actions.LONG_TURN_MS) then
    return
  end
  local start = before.turn and before.turn.status_before or nil
  vim.defer_fn(function()
    local w = words()
    local lines = actions.delta(start, latest().status)
    local rows = actions.rows(summary, w, lines)
    local body = actions.lines(rows, relative(summary.files), M.MAX_FILES)
    -- the hook already rang grace or died for this turn, the card stays silent
    open(body, summary.failed and w.loot_failed or w.loot, summary.failed)
  end, M.SETTLE_MS)
end

return M
