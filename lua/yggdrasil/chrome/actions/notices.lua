-- How a notification stays on screen: the repeats it gathers, how much of a long error fits the popup
-- and the line that burns down under it. Pure logic only.
local M = {}

-- how long the burning line is, and how many lines of an error a popup shows
M.FUSE = 12
M.LINES = 8
-- a window under either size shows one popup at a time, and these many lines of any notice in it
M.SMALL = { columns = 100, lines = 28 }
M.SMALL_LINES = 4

--- Whether the window is small enough that popups would pile up over the code.
---@param columns integer
---@param lines integer
---@return boolean
function M.small(columns, lines)
  return columns < M.SMALL.columns or lines < M.SMALL.lines
end

--- Whether a popup opens at the top, where they all do, or at the bottom because the cursor's line
--- sits under it on a small window.
---@param screen { columns: integer, lines: integer, cursor: integer } cursor is its row on screen, from 1
---@param height integer rows the popup takes, its frame included
---@return boolean
function M.on_top(screen, height)
  -- the tab line over the popup takes the first row
  return not M.small(screen.columns, screen.lines) or screen.cursor > height + 1
end

--- Puts what leaves on its own before what stays, so a long wait never holds back the short notices
--- where only one fits. Each kind keeps its order.
---@param notifs { timeout?: integer }[]
---@return table[]
function M.passing_first(notifs)
  local passing, standing = {}, {}
  for _, notif in ipairs(notifs) do
    table.insert(notif.timeout == 0 and standing or passing, notif)
  end
  return vim.list_extend(passing, standing)
end

--- Folds a notice into the one on screen that says the same, so a repeat counts up instead of
--- stacking another popup.
---@param seen table<string, { id: string, count: integer, leaves: integer }> changed in place
---@param key string what the notice says
---@param now integer milliseconds
---@param stay integer how long it stays on screen
---@return string id, integer count
function M.gather(seen, key, now, stay)
  for name, entry in pairs(seen) do
    if entry.leaves <= now then
      seen[name] = nil
    end
  end
  local entry = seen[key]
  if not entry then
    entry = { id = ("ygg:%s:%d"):format(key, now), count = 0 }
    seen[key] = entry
  end
  entry.count, entry.leaves = entry.count + 1, now + stay
  return entry.id, entry.count
end

--- The part of an error worth a popup: without its stack and never longer than M.LINES, the last line
--- telling where the rest is. With a limit of its own every level is cut there.
---@param lines string[]
---@param level string
---@param key string the key that opens the history
---@param limit? integer the most lines to show on a small window
---@return string[]
function M.brief(lines, level, key, limit)
  if not limit and level ~= "error" and level ~= "warn" then
    return lines
  end
  limit = limit or M.LINES
  local last = #lines
  for index, line in ipairs(lines) do
    if index > 1 and line:match("^%s*stack traceback:") then
      last = index - 1
      break
    end
  end
  if last > limit then
    last = limit - 1
  end
  if last == #lines then
    return lines
  end
  local shown = vim.list_slice(lines, 1, last)
  shown[#shown + 1] = ("%d more lines  %s"):format(#lines - last, key)
  return shown
end

--- The line that burns down while a notice stays.
---@param progress number from 0, just arrived, to 1, about to leave
---@return string lit, string spent
function M.fuse(progress)
  local lit = math.ceil(M.FUSE * (1 - math.max(0, math.min(1, progress))))
  return ("━"):rep(lit), ("─"):rep(M.FUSE - lit)
end

return M
