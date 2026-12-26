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

-- the repos whose tests are running, two runs at once would fight over the same files
local running = {}

function M.run()
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  if running[root] then
    return notify("The tests of " .. vim.fs.basename(root) .. " are still running")
  end
  local cmd = vim.g.yggdrasil_trial_cmd
    or actions.detect(function(file)
      return vim.uv.fs_stat(root .. "/" .. file) ~= nil
    end)
  if not cmd then
    return notify("No test suite found in " .. root, vim.log.levels.WARN)
  end

  local campaign = require("yggdrasil.campaign")
  local quest = campaign.capture(root)
  local task = require("yggdrasil.progress").start({
    id = "yggdrasil_trial:" .. root,
    root = root,
    title = say("title"),
    message = say("facing", { command = table.concat(cmd, " ") }),
  })
  require("yggdrasil.voice").say("trial_started", nil, { quiet = true })
  vim.api.nvim_exec_autocmds("User", {
    pattern = "YggdrasilTrialStarted",
    modeline = false,
    data = { root = root },
  })
  local started = vim.uv.hrtime()
  running[root] = true
  local ok, err = pcall(
    vim.system,
    cmd,
    { cwd = root, text = true, stdout = task.stream.stdout, stderr = task.stream.stderr },
    vim.schedule_wrap(function(result)
      running[root] = nil
      local output = task.stream.log
      local engine = require("yggdrasil.engine")
      local passed = result.code == 0 and (result.signal or 0) == 0
      if
        quest
        and (quest.stage == "verify" or quest.stage == "commit")
        and campaign.matches(root, quest)
      then
        campaign.git_event(
          { root = root, branch = quest.branch, quest = quest },
          passed and "tested" or "failed",
          "Trial · historical run"
        )
      end
      engine.duration("Trial", started, not passed)
      engine.emit(passed and "TrialPassed" or "TrialFailed", { root = root })
      if passed then
        task:done(say("passed"))
        require("yggdrasil.banner").show("felled", { subtitle = say("won") })
        require("yggdrasil.voice").say("trial_passed", { trial_root = root })
      else
        task:fail((task.stream.problem or actions.tail(output, 15)) .. "\n:YggProgress · logs")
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
    running[root] = nil
    task:fail(tostring(err))
  end
end

function M.setup()
  vim.api.nvim_create_user_command("Trial", M.run, { desc = "Run the project's tests" })
end

return M
