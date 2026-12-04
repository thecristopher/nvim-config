-- The prompt forge: a float to write a long ask in, typed into Claude's prompt as one paste so its
-- newlines never send it halfway. Pure logic only, yggdrasil/summon/forge.lua owns the float.
local M = {}

-- a terminal that turned bracketed paste on reads everything between these as pasted text
M.PASTE_START = "\27[200~"
M.PASTE_END = "\27[201~"
-- Claude's prompt needs a beat after a paste before Enter sends it
M.SUBMIT_DELAY_MS = 80

--- The text as one paste, trailing blank lines dropped, nil when there is nothing to send.
---@param lines string[] the forge's buffer
---@return string|nil
function M.paste(lines)
  local text = vim.trim(table.concat(lines, "\n"))
  if text == "" then
    return nil
  end
  return M.PASTE_START .. text .. M.PASTE_END
end

--- The at mention a forge opens with for the lines it was called on, nil for a buffer with no file.
---@param path string path relative to the project, "" for no file
---@param first integer|nil first line of a selection
---@param last integer|nil last line of a selection
---@return string|nil
function M.mention(path, first, last)
  if path == "" then
    return nil
  end
  if not first then
    return "@" .. path
  end
  if first == last then
    return ("@%s#L%d"):format(path, first)
  end
  return ("@%s#L%d-%d"):format(path, math.min(first, last), math.max(first, last))
end

--- Whether a key typed in the forge strikes the typewriter: only the end of a word does, so a
--- sentence sounds like keys and not like a drum roll.
---@param char string the character just typed
---@return boolean
function M.strikes(char)
  return char == " " or char == "." or char == ","
end

return M
