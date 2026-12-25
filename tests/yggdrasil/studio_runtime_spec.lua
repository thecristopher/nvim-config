-- No credentials, subprocesses or requests. Keep the real reservation and playback code.
local prefix = "yggdrasil.voice.studio"
local actions = require(prefix .. ".actions")
local budget = require(prefix .. ".actions.budget")
local saved = {}
local modules =
  { prefix, prefix .. ".store", prefix .. ".fish", "yggdrasil.sound", "yggdrasil.voice.recent" }
local studio, ledger, jobs, played, old_limit, old_enabled, old_daily

describe("studio lifecycle", function()
  before_each(function()
    for _, name in ipairs(modules) do
      saved[name] = package.loaded[name]
    end
    old_limit, old_enabled, old_daily =
      actions.LATE_MS, vim.g.yggdrasil_studio, vim.g.yggdrasil_studio_daily
    vim.g.yggdrasil_studio = true
    actions.LATE_MS = 20
    jobs, played = {}, 0
    ledger = { day = "2026-01-02", mode = "live" }
    package.loaded[prefix] = nil
    package.loaded["yggdrasil.sound"] = {
      audible = function()
        return true
      end,
      speak = function()
        played = played + 1
        return true
      end,
    }
    package.loaded["yggdrasil.voice.recent"] = { get = function() end, note = function() end }
    package.loaded[prefix .. ".fish"] = {
      voice = function(job, cb)
        table.insert(jobs, { job = job, finish = cb })
      end,
    }
    local function empty()
      return {}
    end
    package.loaded[prefix .. ".store"] = {
      key = function()
        return "fake"
      end,
      ledger = function()
        return ledger
      end,
      library = empty,
      path = function(_, model, line)
        return vim.fn.stdpath("state") .. "/mock-" .. model .. line
      end,
      cached = function() end,
      update = function(change, done)
        local data, result = change(ledger)
        ledger = data or ledger
        if done then
          done(true, result)
        end
      end,
    }
    studio = require(prefix)
    studio.role = function()
      return { key = "dummy", voice = "test", takes = {}, banned = {}, recorded = {} }
    end
  end)
  after_each(function()
    studio.stop()
    vim.g.yggdrasil_studio_preload = nil
    for _, name in ipairs(modules) do
      package.loaded[name] = saved[name]
    end
    actions.LATE_MS, vim.g.yggdrasil_studio, vim.g.yggdrasil_studio_daily =
      old_limit, old_enabled, old_daily
  end)
  it("releases a timed out voice once and accounts for late audio without playing it", function()
    local over, started = 0, nil
    studio.perform({}, "trial_failed", {}, function()
      over = over + 1
    end, function(start)
      started = start
    end, nil, nil, "Again")
    assert.equal(1, #jobs)
    assert.is_true(vim.wait(250, function()
      return over == 1
    end))
    assert.is_false(started)
    jobs[1].finish("ok")
    assert.equal(0, played)
    assert.equal(1, over)
    assert.equal(1, ledger.stats.drama)
    assert.same({}, ledger.pending)
  end)
  it("deduplicates requests and reserves the cost before a second take", function()
    vim.g.yggdrasil_studio_daily = budget.cost(6)
    for _, line in ipairs({ "First", "First", "Other" }) do
      studio.perform({}, "trial_failed", {}, nil, nil, nil, nil, line)
    end
    assert.equal(2, #jobs)
    assert.equal(budget.PAID, jobs[1].job.model)
    assert.equal(budget.FREE, jobs[2].job.model)
    jobs[1].finish("failed")
    jobs[2].finish("failed")
    assert.same({}, ledger.pending)
  end)
  it("counts pending paid requests against the monthly cap across jobs", function()
    ledger.month_spent = budget.limits().monthly - budget.cost(6)
    for _, line in ipairs({ "First", "Other" }) do
      studio.perform({}, "trial_failed", {}, nil, nil, nil, nil, line)
    end
    assert.equal(budget.PAID, jobs[1].job.model)
    assert.equal(budget.FREE, jobs[2].job.model)
    jobs[1].finish("ok")
    jobs[2].finish("ok")
    assert.is_true(ledger.month_spent <= budget.limits().monthly)
    assert.same({}, ledger.pending)
  end)

  it("skips audio for unselected replies by default", function()
    studio.prepare({}, { "One", "Two" })
    assert.equal(0, #jobs)
  end)

  it("registers controls even when disabled at startup, then toggles without a restart", function()
    vim.g.yggdrasil_studio = false
    studio.setup()
    assert.equal(2, vim.fn.exists(":Voice"))
    vim.g.yggdrasil_studio = true
    studio.refresh()
    studio.stop()
    vim.g.yggdrasil_studio_preload = nil
    ledger.mode = "local"
    assert.is_nil(studio.perform({}, "trial_failed", {}, nil, nil, nil, nil, "Again"))
    assert.equal(0, #jobs)
  end)
  it("voices Malenia's replies ahead without playing them, and none in local mode", function()
    vim.g.yggdrasil_studio_preload = true
    studio.prepare({}, { "One song", "All of them" })
    assert.equal(2, #jobs)
    jobs[1].finish("ok")
    jobs[2].finish("ok")
    assert.equal(0, played)
    ledger.mode = "local"
    studio.prepare({}, { "Another" })
    assert.equal(2, #jobs)
  end)
end)
