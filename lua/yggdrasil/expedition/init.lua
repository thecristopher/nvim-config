-- :Expedition [minutes] or <leader>je: a focus block. Sounds, animations and quiet notifications
-- step aside, the statusline counts down, and the end ranks the block on its own.
local actions = require("yggdrasil.expedition.actions")

local M = {}

-- when the running block ends, in epoch seconds, for the Claude Code hooks (yggdrasil/claude_ui)
M.STATE_FILE = vim.fn.stdpath("state") .. "/yggdrasil_expedition"

local block = nil

local function words()
  return require("yggdrasil.franchise").current().expedition
end

local function quiet_notify(original)
  return function(message, level, opts)
    if actions.lets_through(level) then
      return original(message, level, opts)
    end
  end
end

local function hush()
  local saved = {
    sound = vim.g.yggdrasil_sound,
    motion = vim.g.yggdrasil_motion,
    notify = vim.notify,
  }
  vim.g.yggdrasil_sound = false
  vim.g.yggdrasil_motion = false
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMotion", modeline = false })
  vim.notify = quiet_notify(saved.notify)
  return saved
end

-- a plugin may have taken vim.notify over meanwhile, that one stays
local function wake(saved, wrapper)
  vim.g.yggdrasil_sound = saved.sound
  vim.g.yggdrasil_motion = saved.motion
  vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilMotion", modeline = false })
  if vim.notify == wrapper then
    vim.notify = saved.notify
  end
end

-- the block's playlist, nil when none is set for this world or the player cannot be asked
local function start_playlist()
  local playlist = require("yggdrasil.music.actions.playlist").pick(
    vim.g.yggdrasil_expedition_playlist,
    require("yggdrasil.franchise").name(),
    require("yggdrasil.themes").current().name
  )
  if playlist and require("yggdrasil.music").play_playlist(playlist) then
    return playlist
  end
  return nil
end

local function stop_timer()
  if block and block.timer and not block.timer:is_closing() then
    block.timer:stop()
    block.timer:close()
  end
end

--- Ends the block: the world wakes up and the block gets its rank.
function M.stop()
  if not block then
    return
  end
  stop_timer()
  local ending = block
  block = nil
  os.remove(M.STATE_FILE)
  wake(ending.saved, ending.wrapper)
  if ending.playlist then
    require("yggdrasil.music").pause()
  end
  require("yggdrasil.utils").refresh_statusline()
  local segment = actions.segment(ending.run, require("yggdrasil.results").current())
  require("yggdrasil.banner").show(
    "great",
    { reward = false, subtitle = actions.subtitle(segment) }
  )
  vim.notify(words().ended, vim.log.levels.INFO, { title = words().name })
  require("yggdrasil.voice").say("expedition_done", { rank = actions.rank(segment) })
end

--- Starts a block of some minutes, or ends the one running.
---@param arg string|nil minutes, "stop" ends it
function M.start(arg)
  if arg == "stop" or (block and (not arg or arg == "")) then
    return M.stop()
  end
  local minutes = actions.minutes(arg)
  if not minutes then
    return vim.notify(
      "Give it the minutes, like :Expedition 45",
      vim.log.levels.WARN,
      { title = words().name }
    )
  end
  if block then
    M.stop()
  end
  vim.notify(
    actions.started(words().started, minutes),
    vim.log.levels.INFO,
    { title = words().name }
  )
  -- the last sound before the quiet
  require("yggdrasil.sound").play("expedition")
  require("yggdrasil.voice").say("expedition", nil, { quiet = true })
  local saved = hush()
  local ends_at = os.time() + minutes * 60
  -- Claude Code's hooks run in their own process and read this to stay quiet too
  require("yggdrasil.utils").write_state(M.STATE_FILE, { tostring(ends_at) })
  block = {
    ends_at = ends_at,
    run = require("yggdrasil.results").current(),
    saved = saved,
    wrapper = vim.notify,
    timer = assert(vim.uv.new_timer()),
    playlist = start_playlist(),
  }
  -- the countdown moves by the minute, a tick every 15 seconds keeps it honest
  block.timer:start(
    15000,
    15000,
    vim.schedule_wrap(function()
      if block and actions.remaining(block.ends_at, os.time()) == 0 then
        return M.stop()
      end
      require("yggdrasil.utils").refresh_statusline()
    end)
  )
  require("yggdrasil.utils").refresh_statusline()
end

--- The statusline countdown, empty while no block runs.
---@return string
function M.statusline()
  if not block then
    return ""
  end
  return ("󱎫 %s %s"):format(
    words().name,
    actions.countdown(actions.remaining(block.ends_at, os.time()))
  )
end

--- The HUD's Today item: the focus block running and the time it has left, nil while none runs.
---@return table|nil
function M.hub_item()
  if not block then
    return nil
  end
  local left = actions.countdown(actions.remaining(block.ends_at, os.time()))
  local ends = tostring(os.date("%H:%M", block.ends_at))
  return {
    icon = "󱎫",
    name = words().name,
    slot = "Focus",
    desc = ("%s left, it ends at %s."):format(left, ends),
    check = function()
      return { words().name, "", "Left    " .. left, "Ends    " .. ends }
    end,
  }
end

function M.setup()
  vim.api.nvim_create_user_command("Expedition", function(command)
    M.start(command.args)
  end, { nargs = "?", desc = "A focus block, :Expedition stop ends it" })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("yggdrasil_expedition", { clear = true }),
    callback = function()
      stop_timer()
      -- a block left behind by a closed nvim would keep Claude's hooks quiet for nothing
      if block then
        os.remove(M.STATE_FILE)
      end
    end,
  })
end

return M
