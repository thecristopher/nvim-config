local recap = require("yggdrasil.music.recap")
local director = require("yggdrasil.voice.director")
local trial = require("yggdrasil.trial.actions")
local result = require("yggdrasil.workbench.results")
local power = require("yggdrasil.settings.power")
local checkpoint = require("yggdrasil.workbench.checkpoint")
local api = vim.api

describe("power and activity", function()
  it("distinguishes external power, battery and unknown readings", function()
    assert.equal("balanced", power.source("Now drawing from 'AC Power'"))
    assert.equal("battery", power.source("Now drawing from 'Battery Power'"))
    assert.equal("battery", power.source("Discharging"))
    assert.equal("balanced", power.source("Charging"))
    assert.is_nil(power.source("unknown"))
  end)
  it("groups activity by project and month without counting paused songs", function()
    local data = {}
    local t = { artist = "Anna", title = "Song", playing = true }
    recap.add(data, "2026-04", "a", "plays", t)
    recap.add(data, "2026-04", "a", "commits", t)
    recap.add(data, "2026-04", "b", "commits", t)
    t.playing = false
    recap.add(data, "2026-05", "b", "commits", t)
    local totals, songs = recap.summary(data, "2026")
    assert.equal(3, totals.commits)
    assert.equal(2, songs[1].commits)
    assert.equal(1, songs[1].plays)
    assert.equal(1, recap.summary(data, "2026-04", "a").commits)
    assert.equal(2, recap.summary(data, "2026-04").commits)
  end)
end)
describe("trial continuity", function()
  it("discards ambiguous names and hashes a single failure", function()
    assert.equal(
      vim.fn.sha256("test_x.py::test_a"),
      trial.failure("FAILED test_x.py::test_a - AssertionError")
    )
    assert.is_nil(trial.failure("FAILED a.py::first\nFAILED b.py::second"))
    assert.equal(vim.fn.sha256("mod::a"), trial.failure("test mod::a ... FAILED"))
    assert.equal(vim.fn.sha256("TestA"), trial.failure("--- FAIL: TestA (0.1s)"))
    assert.is_nil(trial.failure("build failed"))
  end)
  it("resets case streaks, carries a recovery to the next morning and hands off", function()
    local data = {}
    local ctx = { time = 500, project = "x", failed_case = "a", stage = "devoted" }
    local function trial_event(name)
      return director.advance(data, "Aelith", name, ctx)
    end
    trial_event("trial_failed")
    ctx.failed_case = "b"
    trial_event("trial_failed")
    assert.is_truthy(trial_event("trial_failed"):find("Round three"))
    assert.is_truthy(trial_event("trial_failed"):find("That name again"))
    assert.is_truthy(trial_event("trial_passed"):find("speech"))
    ctx.time = ctx.time + 8 * 3600
    assert.is_truthy(trial_event("morning"):find("star"))
    assert.is_truthy(director.advance(data, "Shadowheart", "morning", ctx):find("tally"))
  end)
end)
describe("Codex result markers", function()
  it("requires matching pending requests and ignores replays", function()
    local id = result.request("code-review")
    local marker = 'YGG_RESULT {"skill":"code-review","status":"completed","run":"' .. id .. '"}'
    assert.is_nil(result.consume((marker:gsub("code%-review", "test-plan"))))
    assert.is_nil(result.consume("YGG_RESULT {}"))
    assert.equal("completed", result.consume(marker).status)
    assert.is_nil(result.consume(marker))
  end)
end)
describe("workspace checkpoint", function()
  it(
    "restores splits and cursors, skipping deleted files and preserving the original tab",
    function()
      local root = vim.fn.tempname()
      vim.fn.mkdir(root, "p")
      for _, name in ipairs({ "one", "two", "three" }) do
        vim.fn.writefile({ "hello", "world" }, root .. "/" .. name)
      end
      vim.cmd.tabnew()
      vim.cmd.edit(vim.fn.fnameescape(root .. "/one"))
      vim.cmd.vsplit(vim.fn.fnameescape(root .. "/two"))
      vim.cmd.split(vim.fn.fnameescape(root .. "/three"))
      api.nvim_win_set_cursor(0, { 2, 2 })
      local tab = api.nvim_get_current_tabpage()
      local layout = checkpoint.capture(root)
      vim.fn.delete(root .. "/two")
      checkpoint.restore(root, layout, false)
      assert.are_not.equal(tab, api.nvim_get_current_tabpage())
      assert.equal(2, #api.nvim_tabpage_list_wins(0))
      assert.same({ 2, 2 }, api.nvim_win_get_cursor(0))
      vim.cmd.tabclose()
      vim.cmd.tabclose()
      vim.fn.delete(root, "rf")
    end
  )
end)

describe("running operations", function()
  it("releases duplicate timers and ignores late completions", function()
    local progress = require("yggdrasil.progress")
    local prev = package.loaded["yggdrasil.terminal"]
    package.loaded["yggdrasil.terminal"] = {
      progress = function() end,
      focused = function()
        return true
      end,
    }
    local options = { id = "test_1", title = "Check", message = "Wait" }
    local first = progress.start(options)
    local second = progress.start(options)
    first:done("Late")
    assert.equal(1, progress.count())
    second:done("OK")
    assert.equal(0, progress.count())
    package.loaded["yggdrasil.terminal"] = prev
  end)
end)
