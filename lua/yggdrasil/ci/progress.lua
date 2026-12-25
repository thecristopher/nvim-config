local M = {}

---Summarize only the jobs reported by GitHub, including any active steps.
---@param jobs table[]
---@return string?, number?
function M.summary(jobs)
  if #jobs == 0 then
    return
  end
  local finished, names = 0, {}
  for _, job in ipairs(jobs) do
    if job.status == "completed" then
      finished = finished + 1
    elseif job.status == "in_progress" then
      local name = job.name
      for _, step in ipairs(job.steps or {}) do
        if step.status == "in_progress" then
          name = name .. " › " .. step.name
          break
        end
      end
      table.insert(names, name)
    end
  end
  return ("%d/%d jobs finished\n%s"):format(finished, #jobs, table.concat(names, ", ")),
    finished / #jobs
end

---Inspect one known run on demand without adding any background polling.
---@param run table
---@param dir string
function M.inspect(run, dir)
  local task = require("yggdrasil.progress").start({
    id = "ygg_ci:" .. dir,
    title = run.workflow,
    root = dir,
    message = "Reading jobs for " .. run.sha:sub(1, 8),
  })
  vim.system(
    { "gh", "run", "view", tostring(run.id), "--json", "jobs,headSha,status,conclusion" },
    { cwd = dir, text = true, timeout = 20000 },
    vim.schedule_wrap(function(res)
      local ok, info = pcall(vim.json.decode, res.stdout or "", { luanil = { object = true } })
      if
        res.code ~= 0
        or not ok
        or type(info) ~= "table"
        or info.headSha ~= run.sha
        or type(info.jobs) ~= "table"
      then
        return task:fail("Could not load jobs for this revision")
      end
      local detail, fraction = M.summary(info.jobs)
      for _, job in ipairs(info.jobs) do
        task.stream.stdout(
          nil,
          job.name .. " · " .. (job.conclusion ~= "" and job.conclusion or job.status) .. "\n"
        )
      end
      if detail then
        task:update(detail, fraction)
      end
      local text = (info.status == "completed" and info.conclusion or info.status)
        .. "\n"
        .. (detail or "Waiting for jobs")
      if info.conclusion == "failure" then
        return task:fail(text)
      end
      task:done(text)
    end)
  )
end

return M
