-- Claude Code inside nvim's terminal asks the terminal for a desktop notification (OSC 777) when
-- a turn ends or a permission waits. Nvim swallows it, so it is caught here and posted the way the
-- hook would, with her voice from a take already recorded and its words on the note, unless the
-- hooks already reach the editor and call you back themselves.
local actions = require("yggdrasil.desktop.actions")

local M = {}

local last_hook_at
-- when she last said a moment out loud here, so a calm moment waits its turn like in the hook
local spoke_at

-- she says the moment with a take that already has audio, giving back its words, nil when she
-- stays quiet: no take for it, the calm since her last word, or sound off
local function speak(found)
  local moments = require("yggdrasil.summon.actions.moments")
  local now = vim.uv.now()
  if not moments.speaks(found.moment, spoke_at, now) then
    return nil
  end
  local region = require("yggdrasil.themes").current()
  local path, words =
    require("yggdrasil.voice.studio").cached_line(region, found.moment, found.vars)
  if not path or not require("yggdrasil.sound").speak(path, nil, { force = true }) then
    return nil
  end
  spoke_at = now
  return words
end

-- a focus block keeps every call back quiet, read from the same file the hooks read
local function expedition_on()
  local ok, lines = pcall(vim.fn.readfile, require("yggdrasil.expedition").STATE_FILE, "", 1)
  local ends_at = ok and tonumber(lines[1]) or nil
  return ends_at ~= nil and os.time() < ends_at
end

local function on_request(ev)
  local data = ev.data
  local sequence = type(data) == "table" and data.sequence or data
  local found = actions.claude_moment(actions.terminal_note(sequence))
  if not found or actions.hooks_alive(last_hook_at, os.time()) then
    return
  end
  local desktop = require("yggdrasil.desktop")
  if expedition_on() or not desktop.away() then
    return
  end
  desktop.post_moment(found, {
    said = speak(found),
    cwd = vim.fn.getcwd(),
    session_id = "term-" .. ev.buf,
  })
end

---@param group integer
function M.setup(group)
  vim.api.nvim_create_autocmd("TermRequest", { group = group, callback = on_request })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilClaude",
    callback = function()
      last_hook_at = os.time()
    end,
  })
end

return M
