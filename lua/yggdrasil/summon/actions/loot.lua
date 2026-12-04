-- The card a long turn of Claude's ends on: the files it touched, the lines, the tools, the
-- helpers and the time, labeled in the franchise's words. Pure logic only, yggdrasil/summon/loot.lua
-- shows it in a float.
local M = {}

-- a turn shorter than this ended while you watched, it needs no card
M.LONG_TURN_MS = 20000
-- how long the card stays
M.SHOW_MS = 7000
-- tools named on the card, the rest are counted
M.TOOLS_SHOWN = 3

--- A duration the way the cards say it: seconds, then minutes and seconds.
---@param ms integer
---@return string
function M.duration(ms)
  local seconds = math.floor(ms / 1000)
  if seconds < 60 then
    return ("%ds"):format(seconds)
  end
  return ("%dm %02ds"):format(math.floor(seconds / 60), seconds % 60)
end

local function tools_text(tools)
  local named = {}
  for index, tool in ipairs(tools) do
    if index > M.TOOLS_SHOWN then
      table.insert(named, ("+%d"):format(#tools - M.TOOLS_SHOWN))
      break
    end
    table.insert(named, ("%s ×%d"):format(tool.name, tool.count))
  end
  return table.concat(named, ", ")
end

local function lines_text(lines)
  if not lines or (lines.added == 0 and lines.removed == 0) then
    return nil
  end
  return ("+%d −%d"):format(lines.added or 0, lines.removed or 0)
end

--- The card's rows: a label and its value each, only the ones the turn has.
---@param summary table from yggdrasil.summon.actions summary
---@param words table<string, string> loot_files, loot_lines, loot_tools, loot_crew, loot_time
---@param lines { added: integer, removed: integer }|nil lines this turn added and removed
---@return { label: string, value: string }[]
function M.rows(summary, words, lines)
  local rows = {}
  local function add(label, value)
    if value and value ~= "" then
      table.insert(rows, { label = label, value = value })
    end
  end
  add(words.loot_files, #summary.files > 0 and tostring(#summary.files) or nil)
  add(words.loot_lines, lines_text(lines))
  add(words.loot_tools, tools_text(summary.tools))
  add(words.loot_crew, summary.crew > 0 and tostring(summary.crew) or nil)
  add(words.loot_time, M.duration(summary.duration_ms))
  return rows
end

--- The card's lines with every value lined up after the longest label.
---@param rows { label: string, value: string }[]
---@param files string[] paths relative to the project, listed under the rows
---@param max_files integer
---@return string[]
function M.lines(rows, files, max_files)
  local width = 0
  for _, row in ipairs(rows) do
    width = math.max(width, vim.api.nvim_strwidth(row.label))
  end
  local out = {}
  for _, row in ipairs(rows) do
    local pad = (" "):rep(width - vim.api.nvim_strwidth(row.label))
    table.insert(out, (" %s%s   %s "):format(row.label, pad, row.value))
  end
  if #files > 0 then
    table.insert(out, "")
    for index, file in ipairs(files) do
      if index > max_files then
        table.insert(out, ("   +%d"):format(#files - max_files))
        break
      end
      table.insert(out, "   " .. file)
    end
  end
  return out
end

--- The lines a turn added and removed, from the session totals before and after it.
---@param before { lines_added?: integer, lines_removed?: integer }|nil
---@param after { lines_added?: integer, lines_removed?: integer }|nil
---@return { added: integer, removed: integer }|nil
function M.delta(before, after)
  if not after or not after.lines_added then
    return nil
  end
  before = before or {}
  return {
    added = math.max(0, (after.lines_added or 0) - (before.lines_added or 0)),
    removed = math.max(0, (after.lines_removed or 0) - (before.lines_removed or 0)),
  }
end

return M
