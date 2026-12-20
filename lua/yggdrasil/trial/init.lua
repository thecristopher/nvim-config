-- :Trial runs the project's tests in the background and lets the banner announce the verdict.
local actions = require("yggdrasil.trial.actions")

local M = {}

-- what the franchise says while the tests run, see the trial.* keys in lua/yggdrasil/franchise/lines.lua
local function say(key, vars)
  return require("yggdrasil.franchise").line("trial." .. key, vars)
end

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = say("title"), id = "yggdrasil_trial" })
end

function M.run()
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  local cmd = vim.g.yggdrasil_trial_cmd
    or actions.detect(function(file)
      return vim.uv.fs_stat(root .. "/" .. file) ~= nil
    end)
  if not cmd then
    return notify("No test suite found in " .. root, vim.log.levels.WARN)
  end

  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_trial:" .. root,
    title = say("title"),
    message = say("facing", { command = table.concat(cmd, " ") }),
  })
  require("yggdrasil.voice").say("trial_started", nil, { quiet = true })
  local started = vim.uv.hrtime()
  local ok, err = pcall(
    vim.system,
    cmd,
    { cwd = root, text = true },
    vim.schedule_wrap(function(result)
      local output = (result.stdout or "") .. (result.stderr or "")
      local engine = require("yggdrasil.engine")
      engine.duration("Trial", started, result.code ~= 0)
      engine.emit(result.code == 0 and "TrialPassed" or "TrialFailed", { root = root })
      if result.code == 0 then
        task:done(say("passed"))
        require("yggdrasil.banner").show("felled", { subtitle = say("won") })
        require("yggdrasil.voice").say("trial_passed", { trial_root = root })
      else
        task:fail(actions.tail(output, 15))
        require("yggdrasil.banner").show("died", { subtitle = say("lost") })
        local vars = { trial_root = root }
        local case = actions.failure(output)
        if case then
          vars.failed_case = case
        end
        require("yggdrasil.voice").say("trial_failed", vars)
      end
    end)
  )
  if not ok then
    task:fail(tostring(err))
  end
end

function M.setup()
  vim.api.nvim_create_user_command("Trial", M.run, { desc = "Run the project's tests" })
end

return M
