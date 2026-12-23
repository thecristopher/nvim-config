-- Only take over a playlist started by this session.
local M = {}
local owned
local pending

--- Pick a project override, falling back to late night music at startup.
---@param config table
---@param event string
---@param root string
---@param hour integer
---@return string|nil
function M.pick(config, event, root, hour)
  local name = config[event]
  if event == "project" then
    local night = hour < 6 or hour >= 22
    name = (config.projects or {})[root] or (night and config.night) or name
  end
  if type(name) == "string" and vim.trim(name) ~= "" then
    return name
  end
end

local function start(event, root)
  local config = vim.g.yggdrasil_soundtrack
  if type(config) ~= "table" or vim.g.yggdrasil_music == false then
    return
  end
  local hour = math.floor(assert(tonumber(os.date("%H"))))
  local name = M.pick(config, event, root or require("yggdrasil.git").repo(), hour)
  if not name or require("yggdrasil.utils").platform() ~= "mac" then
    return
  end
  local _, source = require("yggdrasil.music").now_playing()
  if source == "cider" then
    return
  end
  local cmd =
    require("yggdrasil.music.actions.service").apple("playlist", { title = name, artist = owned })
  if not cmd then
    return
  end
  vim.system(
    cmd,
    { text = true, timeout = 6000 },
    vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        return vim.notify("Could not start playlist " .. name, vim.log.levels.WARN)
      end
      local status = vim.trim(result.stdout or "")
      if status == "ok" then
        owned = name
        require("yggdrasil.music").poll()
      elseif status == "busy" then
        owned = nil
      end
    end)
  )
end

local function request(event, root)
  local token = {}
  pending = token
  vim.defer_fn(function()
    if pending == token then
      start(event, root)
    end
  end, 300)
end

--- Listen for project, trial and debugger activity.
function M.setup()
  local group = vim.api.nvim_create_augroup("YggMusicSoundtrack", { clear = true })
  local events = {
    YggdrasilTrialStarted = "tests",
    YggdrasilTrialPassed = "passed",
    YggdrasilTrialFailed = "failed",
    YggdrasilDebugStarted = "debug",
  }
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = vim.tbl_keys(events),
    callback = function(ev)
      request(events[ev.match], ev.data and ev.data.root)
    end,
  })
  vim.api.nvim_create_autocmd("DirChanged", {
    group = group,
    callback = function()
      request("project")
    end,
  })
  if vim.g.yggdrasil_soundtrack then
    vim.defer_fn(function()
      if not pending then
        request("project")
      end
    end, 3200)
  end
end
return M
