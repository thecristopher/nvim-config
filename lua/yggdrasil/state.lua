-- Short read/modify/write transactions. Never wait for another editor on the UI thread.
local M = {}

-- what the file holds when it can be read whole, nil when it cannot, which says nothing about it
local function contents(path)
  local file = io.open(path, "rb")
  if not file then
    return nil
  end
  local text = file:read("*a")
  file:close()
  local stat = vim.uv.fs_stat(path)
  return text and stat and stat.size == #text and text or nil
end

-- the JSON table in a text, nil when it holds none
local function decoded(text)
  local ok, data = pcall(vim.json.decode, text)
  return ok and type(data) == "table" and data or nil
end

-- a name no earlier broken copy has
local function aside_name(path)
  local base = ("%s.corrupt-%d"):format(path, os.time())
  local name, copy = base, 1
  while vim.uv.fs_stat(name) do
    copy = copy + 1
    name = ("%s-%d"):format(base, copy)
  end
  return name
end

--- What a state file holds, moving a broken one aside so its feature goes on. A file that merely
--- could not be read stays where it is.
---@param path string
---@return table|nil data nil when the file cannot be read or moved, so nothing may be written
local function read(path)
  local prior = require("yggdrasil.utils").read_json_state(path)
  if prior then
    return prior
  end
  if not vim.uv.fs_stat(path) then
    return {}
  end
  local text = contents(path)
  if not text then
    return nil
  end
  local data = decoded(text)
  if data then
    return data
  end
  local aside = aside_name(path)
  if not vim.uv.fs_rename(path, aside) then
    return nil
  end
  local message = ("%s was broken, it starts over and the old one is kept as %s"):format(
    vim.fs.basename(path),
    vim.fs.basename(aside)
  )
  vim.schedule(function()
    vim.notify(message, vim.log.levels.WARN, { title = "State" })
  end)
  return {}
end

--- Reads, changes and writes a JSON state file as one step no other editor can cut in on.
---@param path string
---@param change fun(data: table): table|nil, any the new data, nil to write nothing, and a value for done
---@param done? fun(ok: boolean, value: any)
---@param attempts? integer tries left while another editor holds the file, 0 to never wait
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
    local prior = read(path)
    if not prior then
      return false
    end
    local data, value = change(prior)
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
