-- Short read/modify/write transactions. Never wait for another editor on the UI thread.
local M = {}
function M.update(path, change, done, attempts)
  local utils = require("yggdrasil.utils")
  local lock = path .. ".lock"
  local acquired, _, reason = vim.uv.fs_mkdir(lock, 448)
  if not acquired and reason == "ENOENT" and not attempts then
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    acquired = vim.uv.fs_mkdir(lock, 448)
  end
  if not acquired then
    attempts = attempts or 50
    local stat = vim.uv.fs_stat(lock)
    if stat and stat.type == "directory" and os.time() - stat.mtime.sec > 60 then
      vim.uv.fs_rmdir(lock)
    end
    if attempts > 0 then
      vim.defer_fn(function()
        M.update(path, change, done, attempts - 1)
      end, 10)
    elseif done then
      done(false)
    end
    return
  end
  local ok, written, result = pcall(function()
    local prior = utils.read_json_state(path)
    if not prior and vim.uv.fs_stat(path) then
      return false
    end
    local data, value = change(prior or {})
    if data == nil then
      return true, value
    end
    return utils.write_state(path, { vim.json.encode(data) }), value
  end)
  vim.uv.fs_rmdir(lock)
  if done then
    done(ok and written == true, result)
  end
  if not ok then
    vim.notify(tostring(written), vim.log.levels.ERROR, { title = "State" })
  end
end
return M
