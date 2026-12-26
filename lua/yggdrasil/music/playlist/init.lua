local actions = require("yggdrasil.music.actions.companion")
local M = {}
local names = {
  ["elizabeth/limgrave"] = "Aelith · Under the Dark Moon",
  ["elizabeth/limbo"] = "Magik · Queen of Limbo",
  ["elizabeth/shadowfell"] = "Shadowheart · By the Campfire",
  ["elizabeth/westview"] = "Scarlet Witch · Our Little Reality",
}

local function identity(song)
  return vim.fn.tolower(vim.json.encode({ song.artist, song.title, song.album or "" }))
end

local function mark(seen, song)
  seen[identity(song)] = true
  if song.id then
    seen[tostring(song.id)] = true
  end
end

local function known(seen, song)
  return seen[identity(song)] or (song.id and seen[tostring(song.id)])
end

local function missing(list, remote)
  local seen, out = {}, {}
  for _, song in ipairs(remote) do
    mark(seen, song)
  end
  for _, row in ipairs(actions.rows(list)) do
    if not known(seen, row.song) then
      table.insert(out, row.song)
      mark(seen, row.song)
    end
  end
  return out
end

--- Merge against the latest state so events during a network request survive.
---@param list table
---@param remote table[]
function M.import(list, remote)
  local seen = vim.deepcopy(list.hidden or {})
  for _, song in pairs(list.songs) do
    mark(seen, song)
  end
  for _, song in ipairs(remote) do
    if not known(seen, song) then
      actions.edit(list, "add", song, false)
      mark(seen, song)
    end
  end
end

--- Remember local removals without touching the service playlist.
---@param list table
---@param action string
---@param song table
function M.visibility(list, action, song)
  if action == "remove" then
    list.hidden = list.hidden or {}
    mark(list.hidden, song)
  elseif list.hidden then
    list.hidden[identity(song)] = nil
    if song.id then
      list.hidden[tostring(song.id)] = nil
    end
  end
end

--- Resolve one editable playlist. Never recreate a missing link automatically.
---@param run function
---@param key string
---@param list table
---@param source string
---@param play boolean
---@return table?
function M.perform(run, key, list, source, play)
  assert(source == "music" or source == "cider", "Unsupported playlist provider")
  local provider = require("yggdrasil.music.playlist." .. source)
  local sync = list.sync or {}
  local name = sync.name or assert(names[key], "Unknown companion")
  local matches = provider.find(run, name, sync[source])
  assert(#matches <= 1, "Multiple playlists with that name")
  local match = matches[1]
  local id = match and match.id
  if id then
    assert(type(id) == "string" and id:match("^[%w._%-]+$") and id ~= "..", "Invalid playlist ID")
    name = match.name
  else
    assert(not (sync.music or sync.cider or play), "Playlist unavailable")
    assert(next(list.songs), "Save a song first")
  end
  if play then
    return provider.play(run, id)
  end
  assert(not match or match.canEdit == true, "Playlist is read only")
  local remote = id and provider.read(run, id) or {}
  local saved, skipped = provider.write(run, id, name, missing(list, remote))
  return { id = saved, name = name, remote = remote, skipped = skipped }
end

local function execute(cmd)
  local thread = coroutine.running()
  vim.system(
    cmd,
    { text = true, timeout = 130000, stdin = cmd.stdin },
    vim.schedule_wrap(function(result)
      local ok, err = coroutine.resume(thread, result)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.ERROR)
      end
    end)
  )
  local result = coroutine.yield()
  assert(
    result.code == 0,
    cmd[1] == "curl" and "Check Cider v2" or "Check Music and Automation access"
  )
  return result.stdout
end

local function refresh()
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMusicMemory", modeline = false })
end

local function acquire(path, key)
  local lock = path .. "." .. vim.fn.sha256(key) .. ".sync"
  vim.fn.mkdir(vim.fs.dirname(path), "p")
  local stat = vim.uv.fs_stat(lock)
  if stat and os.time() - stat.mtime.sec > 600 then
    vim.uv.fs_rmdir(lock)
  end
  if vim.uv.fs_mkdir(lock, 448) then
    return lock
  end
end

--- Serialize each companion's writes across editors and coalesce concurrent saves.
---@param path string
---@param read function
---@param update function
---@return function, function
function M.new(path, read, update)
  local busy, queued = {}, {}
  local function start(key, play, manual)
    if busy[key] then
      if play then
        return vim.notify("Sync in progress")
      end
      queued[key] = true
      return
    end
    local list = read(key)
    if not manual and list.sync and list.sync.check then
      return
    end
    local _, source = require("yggdrasil.music").now_playing()
    source = source or (list.sync or {}).source or (vim.fn.has("mac") == 1 and "music" or "cider")
    local lock = acquire(path, key)
    if not lock then
      return vim.notify("Playlist busy in another editor")
    end
    busy[key] = true
    local function finish()
      vim.uv.fs_rmdir(lock)
      busy[key] = nil
      refresh()
      if queued[key] then
        queued[key] = nil
        start(key, false, true)
      end
    end
    local function save(ok, result)
      if not ok and manual then
        vim.notify(tostring(result):gsub("^.-:%d+: ", ""), vim.log.levels.WARN)
      end
      if play then
        return finish()
      end
      update(key, function(current)
        local sync = current.sync or {}
        current.sync = sync
        sync.source = source
        sync.check = not ok
          and tostring(result):find("Check playlist before retrying", 1, true) ~= nil
        if sync.check then
          queued[key] = nil
        end
        if ok then
          sync[source], sync.name = result.id, result.name
          M.import(current, result.remote)
          sync.skipped = result.skipped
        end
        sync.pending = not ok or sync.revision ~= (list.sync or {}).revision
        return true
      end, finish, finish)
    end
    coroutine.wrap(function()
      save(pcall(M.perform, execute, key, list, source, play))
    end)()
  end
  return start, function(key)
    return busy[key]
  end
end
return M
