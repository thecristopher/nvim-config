-- Explicit project tasks, with bounded logs and cancellation. Trial keeps its own story.
local M = {}
local actions = require("yggdrasil.tasks.actions")
local running, recent = {}, {}

local function root()
  return vim.fs.root(0, ".git") or vim.fn.getcwd()
end

local function commands(dir)
  local config = vim.g.yggdrasil_tasks
  config = type(config) == "table" and config or {}
  return actions.commands(
    function(file)
      return vim.uv.fs_stat(vim.fs.joinpath(dir, file)) ~= nil
    end,
    require("yggdrasil.utils").read_json_state(vim.fs.joinpath(dir, "package.json")),
    config[dir]
  )
end

local function remember(task)
  table.insert(recent, 1, task)
  if #recent > 12 then
    table.remove(recent)
  end
end

local function finish(task, result)
  running[task.key] = nil
  task.job = nil
  task.status = task.cancelled and "Cancellation requested"
    or (result.code == 0 and "Passed" or "Failed (" .. result.code .. ")")
  require("yggdrasil.engine").duration("Task", task.started, result.code ~= 0)
  if task.cancelled or result.code == 0 then
    task.progress:done(task.status)
  else
    task.progress:fail(task.status)
  end
  remember(task)
  require("yggdrasil.tasks.journal").save(
    task.dir,
    task.name,
    task.status,
    (vim.uv.hrtime() - task.started) / 1e6
  )
end

--- Runs a project task explicitly in the captured repository directory.
---@param dir string
---@param name string
---@param argv string[]
function M.run(dir, name, argv)
  if not actions.valid(argv) then
    return vim.notify("Invalid task arguments", vim.log.levels.WARN)
  end
  local key = dir .. ":" .. name
  if running[key] then
    return vim.notify("Task already running: " .. name, vim.log.levels.WARN)
  end
  local task = {
    key = key,
    dir = dir,
    name = name,
    started = vim.uv.hrtime(),
    efm = vim.bo.errorformat,
    output = "",
    status = "Running",
    progress = require("yggdrasil.progress").start({
      id = "ygg_task:" .. key,
      title = "Task · " .. name,
      message = table.concat(argv, " "),
    }),
  }
  running[key] = task
  local function capture(err, data)
    if err then
      task.output = actions.append(task.output, tostring(err) .. "\n")
    end
    if data then
      task.output = actions.append(task.output, data)
    end
  end
  local ok, job = pcall(
    vim.system,
    argv,
    {
      cwd = dir,
      text = true,
      timeout = 900000,
      stdout = capture,
      stderr = capture,
    },
    vim.schedule_wrap(function(result)
      finish(task, result)
    end)
  )
  if ok then
    task.job = job
  else
    capture(tostring(job))
    finish(task, { code = -1 })
  end
end

local function log(task)
  local output = task.output:gsub("\27%[[%d;]*m", "")
  local lines = vim.split(output, "\n", { plain = true })
  for i, line in ipairs(lines) do
    lines[i] = vim.fn.strtrans(line)
  end
  require("yggdrasil.ui.panel").open({
    title = task.name .. " · " .. task.status,
    lines = lines,
    width = 110,
    footer = "r refresh   c cancel   Q quickfix   q close",
    keys = {
      r = function(_, close)
        close()
        log(task)
      end,
      c = function(_, close)
        if task.job and not task.cancelled then
          task.cancelled = true
          pcall(task.job.kill, task.job, 15)
          close()
        end
      end,
      Q = function(_, close)
        if vim.fn.getcwd() ~= task.dir then
          return vim.notify(
            "Change directory to " .. task.dir .. " before opening quickfix",
            vim.log.levels.WARN
          )
        end
        close()
        vim.fn.setqflist({}, " ", {
          title = task.name,
          lines = vim.split(output, "\n", { plain = true }),
          efm = task.efm,
        })
        vim.cmd.copen()
      end,
    },
  })
end

--- Selects a running or recent task and opens its bounded output.
function M.history()
  local tasks = vim.tbl_values(running)
  vim.list_extend(tasks, recent)
  vim.ui.select(tasks, {
    prompt = "Project task history",
    format_item = function(task)
      return ("%s · %s · %s"):format(vim.fs.basename(task.dir), task.name, task.status)
    end,
  }, function(task)
    if task then
      log(task)
    end
  end)
end

--- Shows available commands without executing them until the user chooses one.
function M.pick()
  local dir = root()
  local available = commands(dir)
  vim.ui.select(vim.fn.sort(vim.tbl_keys(available)), {
    prompt = "Project tasks · " .. vim.fs.basename(dir),
    format_item = function(name)
      return name .. " · " .. table.concat(available[name], " ")
    end,
  }, function(name)
    if name then
      M.run(dir, name, available[name])
    end
  end)
end

--- Registers the project task commands.
function M.setup()
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("yggdrasil_tasks", { clear = true }),
    callback = function()
      for _, task in pairs(running) do
        if task.job then
          pcall(task.job.kill, task.job, 15)
        end
      end
    end,
  })
  vim.api.nvim_create_user_command("YggTaskJournal", function(opts)
    local journal = require("yggdrasil.tasks.journal")
    if opts.args == "clear" then
      return journal.clear()
    end
    if opts.args ~= "" then
      return vim.notify("Use :YggTaskJournal or :YggTaskJournal clear", vim.log.levels.WARN)
    end
    journal.open(root())
  end, {
    nargs = "?",
    complete = function()
      return { "clear" }
    end,
    desc = "Inspect or clear optional task metadata",
  })
  vim.api.nvim_create_user_command("YggTask", M.pick, { desc = "Run a project task" })
  vim.api.nvim_create_user_command(
    "YggTasks",
    M.history,
    { desc = "Inspect or cancel project tasks" }
  )
end

return M
