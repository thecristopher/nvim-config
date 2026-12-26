-- The hook run the way Claude Code runs it, as its own nvim, with a player that only writes down
-- what it was asked to play.
local root = require("yggdrasil.utils").root()

describe("Claude's hook", function()
  local home, state, played

  before_each(function()
    home = vim.fn.tempname()
    state = home .. "/state/nvim"
    played = home .. "/played"
    vim.fn.mkdir(home .. "/bin", "p")
    vim.fn.mkdir(state, "p")
    local player = { "#!/bin/sh", ('echo "$@" >> "%s"'):format(played) }
    vim.fn.writefile(player, home .. "/bin/afplay")
    vim.uv.fs_chmod(home .. "/bin/afplay", 493)
  end)
  after_each(function()
    vim.fn.delete(home, "rf")
  end)

  local function hook(name, env)
    local started = vim.uv.hrtime()
    local result
    vim.system({ vim.v.progpath, "-l", root .. "/claude/hook.lua", name }, {
      stdin = vim.json.encode({ session_id = "claire", cwd = home }),
      text = true,
      env = vim.tbl_extend("force", {
        HOME = home,
        XDG_STATE_HOME = home .. "/state",
        XDG_CONFIG_HOME = home .. "/config",
        XDG_CACHE_HOME = home .. "/cache",
        PATH = home .. "/bin:/usr/bin:/bin",
        NVIM = "",
      }, env or {}),
    }, function(done)
      result = done
    end)
    -- vim.wait and not wait(), which holds back what the hook sends this editor
    assert.is_true(vim.wait(10000, function()
      return result ~= nil
    end, 5))
    assert.equal(0, result.code, result.stderr)
    return (vim.uv.hrtime() - started) / 1e6
  end

  -- the player is on its own by the time the hook leaves, and its file is there before its words
  local function heard(patience)
    local function lines()
      return vim.uv.fs_stat(played) and vim.fn.readfile(played) or {}
    end
    vim.wait(patience or 300, function()
      return #lines() > 0
    end, 10)
    return lines()
  end

  local function save(name, data)
    vim.fn.writefile({ vim.json.encode(data) }, state .. "/" .. name)
  end

  it("rings when Claire's long turn ends", function()
    hook("Stop")
    assert.equal(1, #heard(8000))
  end)

  it("stays quiet with the Sound switch off", function()
    save("yggdrasil_settings.json", { switches = { sound = false } })
    hook("Stop")
    assert.same({}, heard())
  end)

  it("plays at the mixer's volume", function()
    save("yggdrasil_mix.json", { master = 50, ambient = 50 })
    hook("Stop")
    assert.truthy(heard(8000)[1]:find("-v 0.25", 1, true))
  end)

  it("stays quiet with the mixer down", function()
    save("yggdrasil_mix.json", { master = 0 })
    hook("Stop")
    assert.same({}, heard())
  end)

  it("ignores the drafts the editor runs headless", function()
    hook("Stop", { YGGDRASIL_CLAUDE_HEADLESS = "1" })
    assert.same({}, heard())
  end)

  it("reaches the editor and says which Claude it is", function()
    local summon = package.loaded["yggdrasil.summon"]
    local event
    package.loaded["yggdrasil.summon"] = {
      receive = function(received)
        event = received
      end,
    }
    hook("PermissionRequest", { NVIM = vim.v.servername, YGGDRASIL_CLAUDE_PLACE = "tab:HAL-1" })
    vim.wait(500, function()
      return event ~= nil
    end)
    package.loaded["yggdrasil.summon"] = summon
    assert.equal("claire", event.session)
    assert.equal("tab:HAL-1", event.place)
  end)

  it("gives up on an editor too busy to answer", function()
    local socket = home .. "/busy"
    local server = assert(vim.uv.new_pipe(false))
    server:bind(socket)
    server:listen(1, function() end)
    local took = hook("PermissionRequest", { NVIM = socket })
    server:close()
    assert.is_true(took < 3000, "took " .. took)
  end)
end)
