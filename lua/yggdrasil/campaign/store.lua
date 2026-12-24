-- Serialize each editor's requests. SQLite arbitrates between editors.
local M = {}
local worker = require("yggdrasil.utils").root() .. "/scripts/campaign.py"
local queue = {}
local running

local function folder()
  return vim.fn.stdpath("state") .. "/yggdrasil"
end

function M.exists()
  return vim.uv.fs_stat(folder() .. "/campaign.db") ~= nil
end

local function pump()
  if running or #queue == 0 then
    return
  end
  local item = table.remove(queue, 1)
  running = true
  local function done(res)
    running = nil
    local ok, data = pcall(vim.json.decode, res.stdout or "")
    if res.code ~= 0 or not ok or type(data) ~= "table" or data.error then
      local err = ok and type(data) == "table" and data.error
        or "Python 3 with sqlite3 is required. Check :messages."
      if item.fail then
        item.fail()
      end
      vim.notify("Campaign · " .. err, vim.log.levels.WARN, { title = "Quests" })
    elseif item.callback then
      local success, reason = pcall(item.callback, data)
      if not success then
        vim.notify(tostring(reason), vim.log.levels.ERROR, { title = "Quests" })
      end
    end
    pump()
  end
  local ok = pcall(
    vim.system,
    { vim.g.yggdrasil_python or "python3", "-I", worker, item.folder },
    { stdin = item.payload, text = true, timeout = 30000 },
    vim.schedule_wrap(done)
  )
  if not ok then
    done({ code = -1 })
  end
end

function M.request(root, args, callback, fail)
  local request = vim.tbl_extend("force", {}, args)
  if root then
    request.project = vim.fn.sha256(root)
  end
  if args.op == "stats" or args.op == "clean" or args.op == "backup" then
    request.audio_root = vim.fn.stdpath("data") .. "/yggdrasil/voices"
  end
  if args.op == "idle" or args.op == "clean" or args.op == "stats" then
    request.event_days = vim.g.yggdrasil_event_days
    request.task_days = vim.g.yggdrasil_task_days
  end
  table.insert(queue, {
    folder = folder(),
    payload = vim.json.encode(request),
    callback = callback,
    fail = fail,
  })
  pump()
end

function M.drain()
  if running then
    vim.wait(1200, function()
      return not running and #queue == 0
    end, 10)
  end
end
return M
