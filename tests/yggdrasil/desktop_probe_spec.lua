local desktop = require("yggdrasil.desktop")
describe("desktop focus delivery", function()
  local saved, settings, original_wait, waiting
  before_each(function()
    saved = { away = desktop.check_away, post = desktop.post_moment, system = vim.system }
    settings = package.loaded["yggdrasil.settings"]
    package.loaded["yggdrasil.settings"] = {
      state = function()
        return { switches = {} }
      end,
    }
    original_wait = vim.g.yggdrasil_desktop
    vim.g.yggdrasil_desktop = true
    waiting = 0
  end)
  after_each(function()
    rawset(desktop, "check_away", saved.away)
    rawset(desktop, "post_moment", saved.post)
    rawset(vim, "system", saved.system)
    package.loaded["yggdrasil.settings"] = settings
    vim.g.yggdrasil_desktop = original_wait
  end)
  it("lets a transient hook finish its asynchronous delivery before returning", function()
    rawset(desktop, "check_away", function(done)
      vim.schedule(function()
        done(true)
      end)
    end)
    rawset(desktop, "post_moment", function()
      waiting = waiting + 1
    end)
    desktop.moment({ moment = "claude_wrapped" }, { wait = true })
    assert.equal(1, waiting)
  end)
  it("returns immediately to the editor while a focus probe is pending", function()
    local deliver
    rawset(desktop, "check_away", function(done)
      deliver = done
    end)
    rawset(desktop, "post_moment", function()
      waiting = waiting + 1
    end)
    desktop.moment({ moment = "claude_waiting" }, {})
    assert.equal(0, waiting)
    deliver(true)
    assert.equal(1, waiting)
  end)
  it("queries macOS without a shell and returns the parsed application", function()
    local calls, result = {}, nil
    rawset(vim, "system", function(command, _, done)
      calls[#calls + 1] = command
      done({
        code = 0,
        stdout = #calls == 1 and "ASN:0x0-0x123\n"
          or '"CFBundleIdentifier"="com.terrasave.letters"',
      })
    end)
    desktop.probe(function(bundle)
      result = bundle
    end)
    assert.is_true(vim.wait(1000, function()
      return result ~= nil
    end, 5))
    assert.same({ "lsappinfo", "front" }, calls[1])
    assert.same({ "lsappinfo", "info", "-only", "bundleid", "ASN:0x0-0x123" }, calls[2])
    assert.equal("com.terrasave.letters", result)
  end)
end)
