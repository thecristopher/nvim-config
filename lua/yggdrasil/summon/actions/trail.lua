-- The trail Claude leaves through the code in one turn: which lines each edit landed on, so they
-- glow in the buffer and can be walked one by one. Pure logic only, yggdrasil/summon/trail.lua marks
-- them and opens the picker.
local M = {}

-- marks kept per turn, the oldest leave first on a very long one
M.MAX_MARKS = 200

local function clamp_range(first, last, line_count)
  first = math.max(1, math.min(first, line_count))
  last = math.max(first, math.min(last, line_count))
  return { first = first, last = last }
end

-- the first line of the replacement that is not blank, so a leading newline still finds it
local function anchor(text)
  for _, line in ipairs(vim.split(text, "\n", { plain = true })) do
    if vim.trim(line) ~= "" then
      return line
    end
  end
  return nil
end

local function find_text(lines, text)
  local first_line = anchor(text)
  if not first_line then
    return nil
  end
  local height = #vim.split(vim.trim(text), "\n", { plain = true })
  for index, line in ipairs(lines) do
    if line:find(first_line, 1, true) then
      return index, index + height - 1
    end
  end
  return nil
end

--- The line ranges an edit landed on: from the patch Claude Code reported, or by finding each
--- replacement in the buffer when it did not report one.
---@param lines string[] the buffer as it reads after the edit
---@param event { ranges?: { start: integer, count: integer }[], texts?: string[] }
---@return { first: integer, last: integer }[]
function M.ranges_for(lines, event)
  local count = math.max(1, #lines)
  local found = {}
  for _, range in ipairs(event.ranges or {}) do
    local last = range.start + math.max(1, range.count) - 1
    table.insert(found, clamp_range(range.start, last, count))
  end
  if #found > 0 then
    return found
  end
  for _, text in ipairs(event.texts or {}) do
    local first, last = find_text(lines, text)
    if first then
      table.insert(found, clamp_range(first, last, count))
    end
  end
  return found
end

--- Adds an edit's ranges to the turn's trail, skipping a range already on it.
---@param trail { file: string, first: integer, last: integer }[]
---@param file string
---@param ranges { first: integer, last: integer }[]
---@param session? string the Claude that made it
---@return { file: string, first: integer, last: integer, session?: string }[]
function M.add(trail, file, ranges, session)
  local next_trail = vim.deepcopy(trail)
  for _, range in ipairs(ranges) do
    local known = false
    for _, mark in ipairs(next_trail) do
      if mark.file == file and mark.first == range.first then
        mark.last = math.max(mark.last, range.last)
        known = true
      end
    end
    if not known then
      table.insert(
        next_trail,
        { file = file, first = range.first, last = range.last, session = session }
      )
    end
  end
  while #next_trail > M.MAX_MARKS do
    table.remove(next_trail, 1)
  end
  return next_trail
end

--- The trail without what one Claude left, for its next turn.
---@param trail { session?: string }[]
---@param session string
---@return table[]
function M.without(trail, session)
  return vim.tbl_filter(function(mark)
    return mark.session ~= session
  end, trail)
end

--- Whether an edit Claude is about to make would land on a buffer with unsaved changes of yours.
---@param event { hook: string, tool?: string, file?: string }
---@param modified boolean whether that file's buffer has unsaved changes
---@return boolean
function M.collides(event, modified)
  local edits = { Edit = true, MultiEdit = true, Write = true, NotebookEdit = true }
  return event.hook == "PreToolUse" and edits[event.tool] == true and event.file ~= nil and modified
end

return M
