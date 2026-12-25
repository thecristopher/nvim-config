local stream = require("yggdrasil.progress.actions.stream")
local M = {}
local recent = {}

---Keep only the last twelve operations in this editor.
---@param task table
---@param result string
function M.finish(task, result)
  stream.stage(task.stream, nil, vim.uv.now())
  if task.stream.slowest then
    local elapsed = require("yggdrasil.progress.actions").elapsed(task.stream.longest)
    table.insert(
      task.events,
      "Longest observed step · " .. task.stream.slowest .. " · " .. elapsed
    )
  end
  task.result = result
  task.cancel = nil
  table.insert(recent, 1, task)
  recent[13] = nil
end

local function details(task)
  local lines = stream.lines(table.concat(task.events, "\n"))
  local log = stream.lines(task.stream.log)
  vim.list_extend(lines, log)
  require("yggdrasil.ui.panel").open({
    title = task.title,
    lines = lines,
    width = 110,
    footer = "r refresh   m hide/show   Q quickfix   q close"
      .. (task.cancel and "   c cancel" or ""),
    keys = {
      r = function(_, close)
        close()
        details(task)
      end,
      m = function(_, close)
        close()
        if task.timer then
          task.hidden = not task.hidden
          if task.hidden then
            vim.notify(
              "Minimized · :YggProgress",
              vim.log.levels.INFO,
              { id = task.id, title = task.title, timeout = 500 }
            )
          end
        end
      end,
      c = function(_, close)
        if task.cancel then
          task.cancel()
          close()
        end
      end,
      Q = function(_, close)
        local items = stream.locations(log, task.root)
        if #items == 0 then
          return vim.notify("No file locations in this log")
        end
        close()
        vim.fn.setqflist({}, " ", { title = task.title, items = items })
        vim.cmd.copen()
      end,
    },
  })
end

---Show active operations before completed ones.
---@param running table
function M.open(running)
  local tasks = vim.tbl_values(running)
  vim.list_extend(tasks, recent)
  if #tasks == 0 then
    return vim.notify("No recent operations")
  end
  vim.ui.select(tasks, {
    prompt = "Operations",
    format_item = function(t)
      return t.title .. " · " .. (t.result or t.message):match("^[^\n]*")
    end,
  }, function(t)
    if t then
      details(t)
    end
  end)
end
return M
