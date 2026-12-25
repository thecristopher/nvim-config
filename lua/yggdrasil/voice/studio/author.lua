-- Run outside the current project. Only the character brief and event labels go on stdin.
local M = {}

function M.available()
  return vim.g.yggdrasil_dialogue_writer ~= false and vim.fn.executable("codex") == 1
end

function M.run(prompt, done)
  if not M.available() then
    return done({ code = 1 })
  end
  local dir = vim.fn.tempname()
  if vim.fn.mkdir(dir, "", 448) ~= 1 then
    return done({ code = 1 })
  end
  local function finish(result)
    vim.fn.delete(dir, "rf")
    done(result)
  end
  local cmd = {
    "codex",
    "exec",
    "--ephemeral",
    "--skip-git-repo-check",
    "--sandbox",
    "read-only",
    "--ignore-user-config",
    "-",
  }
  local ok = pcall(vim.system, cmd, {
    cwd = dir,
    text = true,
    stdin = "Answer in JSON only. Do not use tools or inspect files.\n" .. prompt,
    timeout = 90000,
  }, vim.schedule_wrap(finish))
  if not ok then
    finish({ code = 1 })
  end
end

return M
