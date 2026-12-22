-- How a notification stays on screen: the repeats it gathers, how much of a long error fits the popup
-- and the line that burns down under it. Pure logic only.
local M = {}

-- how long the burning line is, and how many lines of an error a popup shows
M.FUSE = 12
M.LINES = 8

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
--- telling where the rest is.
---@param lines string[]
---@param level string
---@param key string the key that opens the history
---@return string[]
function M.brief(lines, level, key)
  if level ~= "error" and level ~= "warn" then
    return lines
  end
  local last = #lines
  for index, line in ipairs(lines) do
    if index > 1 and line:match("^%s*stack traceback:") then
      last = index - 1
      break
    end
  end
  if last > M.LINES then
    last = M.LINES - 1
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
