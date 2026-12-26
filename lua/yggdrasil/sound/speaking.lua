-- Who is speaking out loud right now, on this machine. Every editor and Claude's hook write it to
-- state before a line starts and stay quiet while someone else has it, so two voices never overlap.
-- The process that speaks signs it, and one that is gone holds nobody back.
local actions = require("yggdrasil.sound.actions")

local M = {}

local FILE = vim.fn.stdpath("state") .. "/yggdrasil_speaking.json"

local function utils()
  return require("yggdrasil.utils")
end

local function elsewhere(stamp)
  return actions.speaks_elsewhere(stamp, vim.fn.getpid(), os.time(), utils().alive)
end

--- Whether another process is speaking right now.
---@return boolean
function M.elsewhere()
  return elsewhere(utils().read_json_state(FILE))
end

--- Takes the word, unless someone else has it.
---@return boolean taken
function M.claim()
  local taken = false
  -- never waits: a file held by another process means that one is about to speak
  require("yggdrasil.state").update(FILE, function(stamp)
    if elsewhere(stamp) then
      return nil
    end
    taken = true
    return { pid = vim.fn.getpid(), ["until"] = os.time() + actions.LINE_S }
  end, nil, 0)
  return taken
end

--- Leaves the word to the player that goes on after this process is gone.
---@param pid integer
function M.hand_over(pid)
  local stamp = { pid = pid, ["until"] = os.time() + actions.LINE_S }
  utils().write_state(FILE, { vim.json.encode(stamp) })
end

--- Gives the word back, only when it is this process's own.
function M.release()
  local stamp = utils().read_json_state(FILE)
  if stamp and stamp.pid == vim.fn.getpid() then
    os.remove(FILE)
  end
end

return M
