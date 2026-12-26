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

-- a folder of fixtures should not bury the message
M.MOST_NAMED = 30

--- The comments under a message: the files the repo did not have, then the ones left out.
---@param new string[]
---@param skipped string[]
---@return string[]
function M.notes(new, skipped)
  local notes = {}
  if #new > 0 then
    notes = { "", "# New files in this commit:" }
    for index = 1, math.min(#new, M.MOST_NAMED) do
      table.insert(notes, "#   " .. new[index])
    end
    if #new > M.MOST_NAMED then
      table.insert(notes, ("#   and %d more"):format(#new - M.MOST_NAMED))
    end
  end
  return vim.list_extend(notes, require("yggdrasil.git.actions").left_out_comments(skipped))
end

--- An edited draft with its last comments written again, its message as it was.
---@param lines string[]
---@param new string[]
---@param skipped string[]
---@return string[]
function M.renote(lines, new, skipped)
  local last = #lines
  while last > 0 and (vim.trim(lines[last]) == "" or lines[last]:match("^%s*#")) do
    last = last - 1
  end
  return vim.list_extend(vim.list_slice(lines, 1, last), M.notes(new, skipped))
end

--- Why git cannot commit here, nil when nothing known stops it.
---@param state { detached: boolean, rebasing: boolean, conflicts: string[] }
---@return string|nil
function M.blocked(state)
  local reasons = {}
  if state.rebasing then
    table.insert(reasons, "A rebase is in progress. Finish it with git rebase --continue.")
  elseif state.detached then
    table.insert(reasons, "HEAD is detached, no branch would keep the commit. Create one first.")
  end
  if #state.conflicts > 0 then
    local names = table.concat(state.conflicts, ", ")
    table.insert(reasons, "In conflict: " .. names .. "\nSettle them and stage them first.")
  end
  return #reasons > 0 and table.concat(reasons, "\n") or nil
end

--- The last line a hook printed, what it is busy with.
---@param output string
---@return string|nil
function M.last_line(output)
  return vim.trim(output):match("[^\n]+$")
end

return M
