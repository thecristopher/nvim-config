-- Claude Code inside nvim's terminal asks the terminal for a desktop notification (OSC 777) when
-- a turn ends or a permission waits. Nvim swallows it, so it is caught here and posted the way the
-- hook would, with her voice from a take already recorded and its words on the note, unless the
-- hooks already reach the editor and call you back themselves.
local actions = require("yggdrasil.desktop.actions")

local M = {}

local receipts, pending, posted = {}, {}, {}
-- when she last said a moment out loud here, so a calm moment waits its turn like in the hook
local spoke_at

-- she says the moment with a take that already has audio, giving back its words, nil when she
-- stays quiet: no take for it, the calm since her last word, a voice already speaking, or sound off
local function speak(found)
  local moments = require("yggdrasil.summon.actions.moments")
  local now = vim.uv.now()
  if require("yggdrasil.sound").speaking() or not moments.speaks(found.moment, spoke_at, now) then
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
  local cwd = actions.terminal_cwd(vim.api.nvim_buf_get_name(ev.buf))
  if not found or pending[ev.buf] or actions.received(receipts, cwd, found.moment, os.time()) then
    return
  end
  local desktop = require("yggdrasil.desktop")
  if expedition_on() or actions.hooks_alive(posted[ev.buf .. found.moment], os.time()) then
    return
  end
  pending[ev.buf] = true
  desktop.check_away(function(away)
    pending[ev.buf] = nil
    if
      not away
      or expedition_on()
      or not vim.api.nvim_buf_is_valid(ev.buf)
      or actions.received(receipts, cwd, found.moment, os.time())
    then
      return
    end
    posted[ev.buf .. found.moment] = os.time()
    desktop.post_moment(found, {
      said = speak(found),
      cwd = cwd,
      session_id = "term-" .. ev.buf,
    })
  end)
end

---@param group integer
function M.setup(group)
  receipts, pending, posted = {}, {}, {}
  spoke_at = nil
  vim.api.nvim_create_autocmd("TermRequest", { group = group, callback = on_request })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YggdrasilClaude",
    callback = function(ev)
      local event = ev.data and ev.data.event or {}
      local moment = ({
        Stop = "claude_wrapped",
        StopFailure = "claude_failed",
        Notification = "claude_waiting",
        PermissionRequest = "claude_waiting",
      })[event.hook]
      if moment and type(event.cwd) == "string" then
        receipts[event.cwd] = receipts[event.cwd] or {}
        receipts[event.cwd][moment] = os.time()
      end
    end,
  })
  vim.api.nvim_create_autocmd("TermClose", {
    group = group,
    callback = function(ev)
      pending[ev.buf] = nil
      for moment in pairs(actions.WORTH) do
        posted[ev.buf .. moment] = nil
      end
    end,
  })
end

return M
