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
  local signal = result.signal or 0
  local passed = result.code == 0 and signal == 0 and not task.cancelled
  task.status = task.cancelled and "Cancellation requested"
    or (signal ~= 0 and ("Interrupted (" .. signal .. ")"))
    or (passed and "Passed" or "Failed (" .. result.code .. ")")
  require("yggdrasil.engine").duration("Task", task.started, not passed)
  if task.cancelled or passed then
    task.progress:done(task.status)
  else
    local problem = task.progress.stream.problem
    task.progress:fail(
      task.status .. (problem and "\n" .. problem or "") .. "\n:YggProgress · logs"
    )
  end
  remember(task)
  if vim.g.yggdrasil_task_history == true then
    require("yggdrasil.campaign.store").request(task.dir, {
      op = "task",
      name = task.name,
      status = task.status,
      ms = math.floor((vim.uv.hrtime() - task.started) / 1e6),
    })
  end
end

--- Runs a project task explicitly in the captured repository directory.
---@param dir string
---@param name string
---@param argv string[]
function M.run(dir, name, argv)
  if not actions.valid(argv) then
    return vim.notify("Invalid task arguments", vim.log.levels.WARN, { title = "Tasks" })
  end
  local key = dir .. ":" .. name
  if running[key] then
    return vim.notify("Task already running: " .. name, vim.log.levels.WARN, { title = "Tasks" })
  end
  local task = {
    key = key,
    dir = dir,
    name = name,
    started = vim.uv.hrtime(),
    efm = vim.bo.errorformat,
    status = "Running",
    progress = require("yggdrasil.progress").start({
      id = "ygg_task:" .. key,
      title = "Task · " .. name,
      root = dir,
      message = table.concat(argv, " "),
    }),
  }
  running[key] = task
  local ok, job = pcall(
    vim.system,
    argv,
    {
      cwd = dir,
      text = true,
      timeout = 900000,
      stdout = task.progress.stream.stdout,
      stderr = task.progress.stream.stderr,
    },
    vim.schedule_wrap(function(result)
      finish(task, result)
    end)
  )
  if ok then
    task.job = job
    task.progress.cancel = function()
      if task.job and not task.cancelled then
        task.cancelled = true
        pcall(task.job.kill, task.job, 15)
      end
    end
  else
    task.progress.stream.stdout(tostring(job))
    finish(task, { code = -1 })
  end
end

local function log(task)
  local output = task.progress.stream.log:gsub("\27%[[%d;]*m", "")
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
            vim.log.levels.WARN,
            { title = "Tasks" }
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
  vim.api.nvim_create_user_command(
    "YggProgress",
    require("yggdrasil.progress").open,
    { desc = "Inspect recent operations" }
  )
  vim.api.nvim_create_user_command("YggTask", M.pick, { desc = "Run a project task" })
  vim.api.nvim_create_user_command(
    "YggTasks",
    M.history,
    { desc = "Inspect or cancel project tasks" }
  )
end

return M
