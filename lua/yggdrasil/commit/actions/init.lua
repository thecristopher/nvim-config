-- The commit draft's pure logic: the prompt Claude drafts from and the message read back from the
-- edited buffer.
local M = {}

--- The line that tells Claude the tone, from the vibe typed or none.
---@param vibe string trimmed, empty when skipped
---@param what string what the vibe colors, like "message" or "opener"
---@return string
function M.vibe_line(vibe, what)
  if vibe == "" then
    return "No specific vibe set. Follow the style guide naturally."
  end
  return ('The user set the vibe: "%s". Let that color the tone of the %s.'):format(vibe, what)
end

--- The prompt Claude drafts the commit message from.
---@param opts { style: string[], vibe: string, branch: string, log: string, diff: string }
---@return string
function M.prompt(opts)
  local lines = { "Write a git commit message for the staged diff below.", "" }
  vim.list_extend(lines, opts.style)
  vim.list_extend(lines, {
    "",
    M.vibe_line(opts.vibe, "message"),
    "",
    "Current branch: " .. opts.branch,
    "Recent commits (for tone reference):",
    opts.log,
    "",
    "Staged diff:",
    opts.diff,
    "",
    "Output ONLY the commit message. No explanation, no code fences, no preamble.",
  })
  return table.concat(lines, "\n")
end

--- The message in the edited draft: every comment line left out, trimmed.
---@param lines string[]
---@return string empty when nothing but comments is left
function M.message(lines)
  local kept = vim.tbl_filter(function(line)
    return not line:match("^%s*#")
  end, lines)
  return vim.trim(table.concat(kept, "\n"))
end

--- The last line a hook printed, what it is busy with.
---@param output string
---@return string|nil
function M.last_line(output)
  return vim.trim(output):match("[^\n]+$")
end

return M
