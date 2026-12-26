-- Headless claude runner shared by the commit and PR drafters.
local actions = require("yggdrasil.claude.actions")

local M = {}

local function find_bin()
  local home = vim.fs.normalize(vim.uv.os_homedir() or "")
  local appdata = vim.fs.normalize(vim.env.APPDATA or "")
  return actions.resolve(
    vim.g.yggdrasil_claude_bin,
    vim.fn.exepath("claude"),
    actions.fallback_paths(home, appdata, vim.fn.has("win32") == 1),
    function(path)
      return vim.fn.executable(path) == 1
    end
  )
end

-- cb always gets a vim.system style result, even when claude never started. opts.quiet skips the
-- accessing sounds, for runs nobody asked for and nobody waits on, opts.model picks the model
function M.run(prompt, cb, opts)
  local quiet = opts and opts.quiet
  local bin = find_bin()
  if not bin then
    return vim.schedule(function()
      cb({
        code = -1,
        stdout = "",
        stderr = "claude not found. Add its folder to PATH or set vim.g.yggdrasil_claude_bin.",
      })
    end)
  end

  if not quiet then
    require("yggdrasil.sound").play("accessing")
  end
  local ok, err = pcall(vim.system, actions.command(bin, opts and opts.model), {
    text = true,
    stdin = prompt,
    cwd = opts and opts.cwd,
    env = actions.ENV,
    timeout = actions.TIMEOUT_MS,
  }, function(res)
    vim.schedule(function()
      if not quiet then
        require("yggdrasil.sound").play("accessed")
      end
      cb(actions.explain(res))
    end)
  end)
  if not ok then
    vim.schedule(function()
      cb({ code = -1, stdout = "", stderr = tostring(err) })
    end)
  end
end

return M
