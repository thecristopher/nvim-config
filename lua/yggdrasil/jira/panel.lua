-- A keyboard first work queue, refreshed in place when background data arrives.
local M = {}
local current

--- Builds a work queue with visible project shortcuts and stable issue rows.
---@param issues? table[]
---@param opts table
---@return string[], table, string[]
function M.content(issues, opts)
  local counts =
    require("yggdrasil.jira.actions").metrics(issues or {}, os.date("%Y-%m-%d") --[[@as string]])
  local projects = vim.fn.sort(vim.tbl_keys(counts.projects))
  local lines = {
    ("%d pending   %d active   %d overdue"):format(counts.pending, counts.active, counts.overdue),
    opts.fetched and ("Updated " .. os.date("%H:%M", opts.fetched)) or "Not loaded yet",
    "",
  }
  local shortcuts = {}
  for index = 1, math.min(9, #projects) do
    local project = projects[index]
    shortcuts[#shortcuts + 1] = ("[%d] %s (%d)"):format(index, project, counts.projects[project])
  end
  if #shortcuts > 0 then
    lines[#lines + 1] = table.concat(shortcuts, "   ")
    lines[#lines + 1] = ""
  end
  if opts.error then
    lines[#lines + 1] = opts.error
    lines[#lines + 1] = ""
  end
  if not issues or #issues == 0 then
    lines[#lines + 1] = opts.running and "Loading assigned work…"
      or (
        issues and "No pending work."
        or "Jira needs a site, email and Keychain service. See the guide."
      )
  end
  local rows = {}
  for _, issue in ipairs(issues or {}) do
    lines[#lines + 1] = ("%-14s %-16s %s"):format(issue.key, issue.status, issue.summary)
    rows[#lines] = issue
  end
  return lines, rows, projects
end

--- Opens assigned work and preserves selection when a background refresh arrives.
---@param issues? table[]
---@param opts table
---@return integer, integer
function M.open(issues, opts)
  if current and vim.api.nvim_win_is_valid(current) then
    vim.api.nvim_win_close(current, true)
  end
  local lines, rows, projects = M.content(issues, opts)
  local keys = {
    ["<CR>"] = function(row, close)
      if rows[row] then
        local issue = rows[row]
        close()
        opts.take(issue)
      end
    end,
    p = function(row, close)
      if rows[row] then
        local key = rows[row].key
        close()
        opts.ticket(key)
      end
    end,
    o = function(row)
      if rows[row] then
        opts.browse(rows[row])
      end
    end,
    r = opts.refresh,
  }
  for index = 1, 9 do
    keys[tostring(index)] = function(_, close)
      if projects[index] then
        local project = projects[index]
        close()
        opts.project(project)
      end
    end
  end
  local panel = require("yggdrasil.ui.panel")
  local panel_opts = {
    title = "Jira · Assigned work",
    lines = lines,
    width = 100,
    height = math.min(24, #lines),
    footer = "Enter next step · p repository · 1-9 project · o issue · r refresh · q close",
    keys = keys,
  }
  local win, buf = panel.open(panel_opts)
  current = win
  local id = vim.api.nvim_create_autocmd("User", {
    pattern = "YggdrasilJiraChanged",
    callback = function()
      if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then
        return true
      end
      local cursor = vim.api.nvim_win_get_cursor(win)
      local selected = rows[cursor[1]]
      local latest, status = opts.snapshot()
      lines, rows, projects = M.content(latest, status)
      panel_opts.height = math.min(24, #lines)
      require("yggdrasil.chrome.surface").stop(win)
      vim.api.nvim_win_set_config(
        win,
        panel.geometry(vim.o.columns, vim.o.lines, 100, panel_opts.height)
      )
      vim.bo[buf].modifiable = true
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
      vim.bo[buf].modifiable = false
      for row, issue in pairs(rows) do
        if selected and issue.key == selected.key then
          cursor[1] = row
        end
      end
      vim.api.nvim_win_set_cursor(win, { math.min(cursor[1], #lines), 0 })
    end,
  })
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      pcall(vim.api.nvim_del_autocmd, id)
      if current == win then
        current = nil
      end
    end,
  })
  return win, buf
end

return M
