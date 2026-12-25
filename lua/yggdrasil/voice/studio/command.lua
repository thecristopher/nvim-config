-- :Voice, the studio's controls: status, the week's stats, live or local, write fresh takes now, what was said last,
-- ban it, prune, export and import.
local M = {}

M.SUBCOMMANDS = {
  "status",
  "forget",
  "stats",
  "live",
  "local",
  "write",
  "last",
  "ban",
  "prune",
  "export",
  "import",
}

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "Voice studio" })
end

local function write()
  notify("Asking Codex for fresh takes…")
  require("yggdrasil.voice.studio").write_now(function(added)
    notify(
      added > 0 and ("%d fresh takes joined the role"):format(added) or "No fresh takes came back"
    )
  end)
end

local function last()
  local said = require("yggdrasil.voice").last()
  if not said then
    return notify("Nobody has said anything yet")
  end
  local take = require("yggdrasil.voice.studio").last()
  local lines = {
    ("%s at %s, %s:"):format(said.character, said.moment, said.spoke and "out loud" or "written"),
    said.line,
  }
  if
    take
    and take.line
    and require("yggdrasil.voice.studio.actions").plain(take.line) == said.line
  then
    vim.list_extend(lines, { "", "Take: " .. take.take, "Ban it with :Voice ban" })
  end
  notify(table.concat(lines, "\n"))
end

local function ban()
  local take = require("yggdrasil.voice.studio").ban_last()
  if not take then
    return notify("No studio take to ban yet", vim.log.levels.WARN)
  end
  notify("Banned, it will never be said again:\n" .. take)
end

local HANDLERS = {
  forget = function()
    if require("yggdrasil.voice.studio.memory").clear() then
      notify("Project dialogue history cleared")
    else
      notify("Could not remove dialogue history", vim.log.levels.ERROR)
    end
  end,
  status = function()
    notify(table.concat(require("yggdrasil.voice.studio").status(), "\n"))
  end,
  stats = function()
    notify(table.concat(require("yggdrasil.voice.studio").stats(), "\n"))
  end,
  live = function()
    require("yggdrasil.voice.studio").set_mode("live")
    notify("Live: new takes are voiced through Fish Audio")
  end,
  ["local"] = function()
    require("yggdrasil.voice.studio").set_mode("local")
    notify("Local: only cached takes play, Fish Audio is never called")
  end,
  write = write,
  last = last,
  ban = ban,
  prune = function(arg)
    local prune = require("yggdrasil.voice.studio.prune")
    if arg == "all" then
      prune.all()
      return notify("Cache emptied, recorded clips kept")
    end
    notify(("Pruned %d takes nobody needs"):format(prune.run()))
  end,
  export = function(arg)
    require("yggdrasil.voice.studio.archive").export(arg)
  end,
  import = function(arg)
    require("yggdrasil.voice.studio.archive").import(arg)
  end,
}

local function run(cmd)
  local name, arg = cmd.args:match("^(%S*)%s*(.-)$")
  local handler = HANDLERS[name ~= "" and name or "status"]
  if not handler then
    return notify("Unknown :Voice " .. name, vim.log.levels.WARN)
  end
  handler(arg)
end

---Registers :Voice.
function M.setup()
  vim.api.nvim_create_user_command("Voice", run, {
    nargs = "*",
    complete = function(lead, line)
      if line:match("^%S+%s+%S+%s") then
        return vim.fn.getcompletion(lead, "file")
      end
      return M.SUBCOMMANDS
    end,
    desc = "The voice studio: status, stats, live, local, write, last, ban, prune, export, import",
  })
end

return M
