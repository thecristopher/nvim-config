-- Small project wide helpers that more than one module needs.
local M = {}

--- Hashes text with djb2, small and stable across sessions and machines.
---@param text string
---@return integer
function M.hash(text)
  local value = 5381
  for index = 1, #text do
    value = (value * 33 + text:byte(index)) % 4294967296
  end
  return value
end

--- Adds execute next to every read permission, the way `chmod +x` does.
---@param perm string from getfperm, like "rw-r--r--"
---@return string like "rwxr-xr-x"
function M.executable_perm(perm)
  return (perm:gsub("r(.)%-", "r%1x"))
end

--- Names the OS nvim runs on, the way modules that shell out to it choose their commands.
---@return "mac"|"windows"|"linux"
function M.platform()
  if vim.fn.has("mac") == 1 then
    return "mac"
  end
  if vim.fn.has("win32") == 1 then
    return "windows"
  end
  return "linux"
end

--- Writes one of Yggdrasil's own state files (tallies, the region of the day, caches). Losing
--- the last write to a crash costs nothing, so it skips the fsync that makes writefile take
--- milliseconds instead of microseconds, which matters for files written on every save. A whole
--- write lands in a temporary file renamed over the old one, so another nvim reading it at the
--- same moment sees the old content or the new one, never an empty file.
---@param path string
---@param lines string[]
---@param flags? string extra writefile flags, like "a" to append
---@return boolean ok
function M.write_state(path, lines, flags)
  flags = flags or ""
  if flags:find("a", 1, true) then
    return (pcall(vim.fn.writefile, lines, path, flags .. "S"))
  end
  local temporary = ("%s.%d.tmp"):format(path, vim.uv.os_getpid())
  local written = pcall(vim.fn.writefile, lines, temporary, flags .. "S")
  if written and vim.uv.fs_rename(temporary, path) then
    return true
  end
  os.remove(temporary)
  return false
end

-- the last text read from each state file, by path, with the stat it was read at
local read_cache = {}

-- whether two stats describe the same version of a file
local function same_version(a, b)
  return a.size == b.size and a.mtime.sec == b.mtime.sec and a.mtime.nsec == b.mtime.nsec
end

--- Reads and decodes a JSON state file, rereading the disk only when the file changed, since
--- statusline pieces read their state on every repaint. Every call gets its own table.
---@param path string
---@return table|nil decoded nil when the file is missing or is not valid JSON
function M.read_json_state(path)
  local stat = vim.uv.fs_stat(path)
  if not stat then
    read_cache[path] = nil
    return nil
  end
  local cached = read_cache[path]
  if not (cached and same_version(cached.stat, stat)) then
    local ok, lines = pcall(vim.fn.readfile, path)
    if not ok then
      -- a file that could not be read this once is asked for again, not remembered as empty
      return nil
    end
    cached = { stat = stat, text = table.concat(lines, "\n") }
    read_cache[path] = cached
  end
  local decoded_ok, decoded = pcall(vim.json.decode, cached.text)
  return decoded_ok and type(decoded) == "table" and decoded or nil
end

--- Whether a process still runs. Signal 0 only asks, and EPERM means it does but belongs to
--- someone else.
---@param pid integer
---@return boolean
function M.alive(pid)
  local ok, _, name = vim.uv.kill(pid, 0)
  return ok == 0 or name == "EPERM"
end

--- The names in a folder, sorted, and an empty list when it does not exist. Use it instead of
--- readdir, which prints E484 for a missing folder even inside pcall, since it never throws.
---@param dir string
---@return string[]
function M.list_dir(dir)
  local names = {}
  local handle = vim.uv.fs_scandir(dir)
  while handle do
    local name = vim.uv.fs_scandir_next(handle)
    if not name then
      break
    end
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

--- Repaints the statusline. lualine draws one global statusline, so only the current window is
--- refreshed: refreshing every window lets lualine lose track of the focused one in command mode
--- and paint the inactive line over the real one. Calls that land in the same tick share one
--- repaint, so the grace, the ECG and the music moving on the same frame redraw once.
local statusline_pending = false
--- The folder Yggdrasil lives in: this repo, whether it is the config itself or installed as a
--- plugin inside another config. Sounds, portraits and lore live under it.
---@return string
function M.root()
  local source = debug.getinfo(1, "S").source:gsub("^@", "")
  return vim.fn.fnamemodify(source, ":p:h:h:h:h")
end

function M.refresh_statusline()
  if statusline_pending then
    return
  end
  statusline_pending = true
  vim.schedule(function()
    statusline_pending = false
    local ok, lualine = pcall(require, "lualine")
    if ok then
      lualine.refresh({ place = { "statusline" }, scope = "window" })
    end
  end)
end

-- Neovim 0.13 deprecates the calls below for new ones that older versions lack, so each helper takes
-- the new one when it is there and the old one otherwise, keeping 0.11 and 0.12 working

--- Sets a window's width.
---@param win integer
---@param width integer
function M.set_width(win, width)
  if vim.api.nvim_win_resize then
    vim.api.nvim_win_resize(win, width, -1)
    return
  end
  ---@diagnostic disable-next-line: deprecated
  vim.api.nvim_win_set_width(win, width)
end

--- Sets a window's height.
---@param win integer
---@param height integer
function M.set_height(win, height)
  if vim.api.nvim_win_resize then
    vim.api.nvim_win_resize(win, -1, height)
    return
  end
  ---@diagnostic disable-next-line: deprecated
  vim.api.nvim_win_set_height(win, height)
end

--- The buffer for a uri, created unloaded when none has it yet.
---@param uri string
---@return integer
function M.uri_to_buf(uri)
  if vim.uri and vim.uri.to_buf then
    return vim.uri.to_buf(uri)
  end
  ---@diagnostic disable-next-line: deprecated
  return vim.uri_to_bufnr(uri)
end

--- Highlights the text a yank or put just touched. Call it from TextYankPost.
---@param opts table vim.hl options (higroup, timeout)
function M.highlight_operation(opts)
  if vim.hl.hl_op then
    vim.hl.hl_op(opts)
    return
  end
  ---@diagnostic disable-next-line: deprecated
  vim.hl.on_yank(opts)
end

return M
