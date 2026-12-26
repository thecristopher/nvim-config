-- Finds the claude binary and builds its argv, kept pure so the Windows quirks can be tested anywhere.
local M = {}

M.DISALLOWED_TOOLS =
  "Bash Edit Write NotebookEdit Read Grep Glob Task WebFetch WebSearch Agent Artifact"

-- installers drop claude in these spots even when PATH never learned about them
function M.fallback_paths(home, appdata, is_windows)
  if is_windows then
    return {
      home .. "/.local/bin/claude.exe",
      appdata .. "/npm/claude.cmd",
      home .. "/.claude/local/claude.cmd",
    }
  end
  return {
    home .. "/.local/bin/claude",
    home .. "/.claude/local/claude",
  }
end

function M.resolve(override, on_path, fallbacks, is_executable)
  if override and override ~= "" then
    return override
  end
  if on_path and on_path ~= "" then
    return on_path
  end
  for _, path in ipairs(fallbacks) do
    if is_executable(path) then
      return path
    end
  end
  return nil
end

-- a draft that takes longer than this is stuck, and the progress bar would spin forever
M.TIMEOUT_MS = 180000
-- vim.system sets this code when it stops a process at its timeout
M.TIMEOUT_CODE = 124

--- Turns a run that hit the timeout into a result that says so, leaving every other one alone.
---@param result { code: integer, stdout: string|nil, stderr: string|nil }
---@return { code: integer, stdout: string|nil, stderr: string|nil }
function M.explain(result)
  if result.code ~= M.TIMEOUT_CODE then
    return result
  end
  return {
    code = result.code,
    stdout = "",
    stderr = ("claude gave no answer in %d minutes and was stopped"):format(M.TIMEOUT_MS / 60000),
  }
end

-- the drafts are read by code and by other people, so they never wear the week's character
M.PLAIN_SETTINGS = vim.json.encode({ outputStyle = "default" })

-- the small jobs nobody drafts with, like a song's translation
M.FAST_MODEL = "claude-haiku-5-5"

-- a draft is no turn of yours: without the editor's socket its hooks reach no panel, and the hook
-- itself stays quiet when it reads the second one
M.ENV = { NVIM = "", YGGDRASIL_CLAUDE_HEADLESS = "1" }

--- The headless call. The prompt rides on stdin because cmd.exe cuts arguments at the first newline
--- and caps them at 8k.
---@param bin string
---@param model? string the CLI's own default when nil
---@return string[]
function M.command(bin, model)
  local cmd = { bin, "-p", "--disallowedTools", M.DISALLOWED_TOOLS, "--settings", M.PLAIN_SETTINGS }
  return model and vim.list_extend(cmd, { "--model", model }) or cmd
end

return M
