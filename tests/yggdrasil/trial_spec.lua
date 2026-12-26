describe("running the tests twice", function()
  local kept, runs, finish

  local STUBS =
    { "yggdrasil.progress", "yggdrasil.voice", "yggdrasil.campaign", "yggdrasil.banner" }

  before_each(function()
    kept, runs = { system = vim.system, notify = vim.notify, cmd = vim.g.yggdrasil_trial_cmd }, 0
    for _, name in ipairs(STUBS) do
      kept[name] = package.loaded[name] or false
    end
    package.loaded["yggdrasil.progress"] = {
      start = function()
        return {
          stream = require("yggdrasil.progress.actions.stream").new(),
          done = function() end,
          fail = function() end,
        }
      end,
    }
    package.loaded["yggdrasil.voice"] = { say = function() end }
    package.loaded["yggdrasil.campaign"] = { capture = function() end }
    package.loaded["yggdrasil.banner"] = { show = function() end }
    vim.notify = function() end
    vim.g.yggdrasil_trial_cmd = { "vows" }
    rawset(vim, "system", function(_, _, done)
      runs, finish = runs + 1, done
    end)
    package.loaded["yggdrasil.trial"] = nil
  end)

  after_each(function()
    rawset(vim, "system", kept.system)
    vim.notify, vim.g.yggdrasil_trial_cmd = kept.notify, kept.cmd
    for _, name in ipairs(STUBS) do
      package.loaded[name] = kept[name] or nil
    end
  end)

  it("waits for Claire's first run, then takes another", function()
    local trial = require("yggdrasil.trial")
    trial.run()
    trial.run()
    assert.equal(1, runs)
    finish({ code = 0 })
    vim.wait(100)
    trial.run()
    assert.equal(2, runs)
  end)
end)
