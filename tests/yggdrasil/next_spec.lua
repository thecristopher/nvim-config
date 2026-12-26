local actions = require("yggdrasil.next.actions")

local function repo(fields)
  return vim.tbl_extend("force", {
    branch = "feature/HAL-1-vows",
    base = "staging",
    changes = 0,
    conflicts = 0,
    ahead = 0,
    unpushed = 0,
    behind = 0,
  }, fields or {})
end

local function first(facts)
  return actions.steps(facts)[1]
end

describe("the next steps", function()
  it("follow Inde's work from the edit to the merge", function()
    local function press(fields, more)
      return first(vim.tbl_extend("force", { repo = repo(fields) }, more or {})).press
    end
    assert.equal("w", press({ changes = 1 }, { modified = true }))
    assert.equal("pc", press({ changes = 2 }))
    assert.equal("TT", press({ changes = 2 }, { trial = "failed" }))
    assert.equal("pp", press({ ahead = 1 }))
    local open = { state = "OPEN", number = 7, url = "https://haligtree.co/pull/7" }
    assert.equal("pp", press({ ahead = 2, unpushed = 1, pull = open }))
    assert.equal(open.url, first({ repo = repo({ ahead = 2, pull = open }) }).target)
    assert.equal("gM", press({ ahead = 2, pull = { state = "MERGED" } }))
  end)

  it("never claim a PR is missing when GitHub did not answer", function()
    local step = first({ repo = repo({ ahead = 1, pull_unknown = true }) })
    assert.equal("open or update the PR", step.text)
    assert.is_truthy(step.why:find("GitHub did not say", 1, true))
  end)

  it("open another PR for Claire's branch after the last one was closed", function()
    local step = first({ repo = repo({ ahead = 2, pull = { state = "CLOSED" } }) })
    assert.equal("open the PR", step.text)
    assert.is_truthy(step.why:find("closed", 1, true))
  end)

  it("lead a ticket's commits to its PR or back to Claude", function()
    local quest = { key = "HAL-1", stage = "implement" }
    local away = { { key = "HAL-1", step = "open its PR" } }
    local steps = actions.steps({ repo = repo({ ahead = 1 }), quest = quest, away = away })
    assert.same({ "publish", "HAL-1" }, { steps[1].act, steps[1].target })
    assert.same({ "resume", "HAL-1" }, { steps[2].act, steps[2].target })
  end)

  it("ask for a branch before a commit on staging, and for conflicts before anything", function()
    assert.equal("gN", first({ repo = repo({ branch = "staging", changes = 1 }) }).press)
    assert.equal("ps", first({ repo = repo({ changes = 3, conflicts = 1 }) }).press)
    assert.equal("gj", first({ repo = repo({ branch = "staging", behind = 4 }) }).press)
  end)

  it("never ask to commit what Claude is still building", function()
    for _, step in ipairs(actions.steps({ builder = "HAL-1", repo = repo({ changes = 3 }) })) do
      assert.are_not.equal("pc", step.press)
    end
  end)

  it("put every Claude that needs Inde first", function()
    local steps = actions.steps({
      away = { { key = "HAL-1", step = "open its PR" }, { key = "HAL-2" } },
      modified = true,
    })
    assert.equal("HAL-1: open its PR", steps[1].text)
    assert.equal("answer HAL-2", steps[2].text)
    assert.equal("w", steps[3].press)
  end)

  it("always end with the queue and a ticket to find", function()
    local steps = actions.steps({ queue = "Malenia's letter" })
    assert.same({ "jh", "jT" }, { steps[1].press, steps[2].press })
    assert.equal("Malenia's letter", steps[1].why)
  end)

  it("line up in columns with their reasons", function()
    local rows = actions.rows(actions.steps({ repo = repo({ changes = 2 }) }))
    assert.equal(rows[1]:find("2 files changed", 1, true), rows[2]:find("not tested", 1, true))
  end)

  it("press only keys the leader has", function()
    local known = {}
    for _, binding in ipairs(require("yggdrasil.leader.actions").BINDINGS) do
      known[binding.key] = true
    end
    for _, press in ipairs({ "w", "TT", "pn", "ps", "jh", "jT" }) do
      assert.is_true(known[press], press)
    end
  end)
end)

describe("what cannot wait", function()
  it("is silent on any ordinary moment of Claire's work", function()
    assert.is_nil(actions.alert({}))
    assert.is_nil(actions.alert({ repo = repo({ changes = 3, ahead = 2, behind = 1 }) }))
  end)

  it("counts the seconds before Inde's PR first of all", function()
    local facts = { countdown = 3, repo = repo({ conflicts = 1 }), away = { { key = "HAL-1" } } }
    assert.is_truthy(actions.alert(facts).text:find("PR in 3 s, any key waits", 1, true))
  end)

  it("names conflicts before a Claude that waits", function()
    local facts =
      { repo = repo({ conflicts = 2 }), away = { { key = "HAL-1" }, { key = "HAL-2" } } }
    assert.equal("󰀦 2 conflicts", actions.alert(facts).text)
    facts.repo = nil
    assert.equal("󰚩 HAL-1 waits +1", actions.alert(facts).text)
  end)
end)

describe("the bar over a Claude", function()
  it("tells its step and the way back", function()
    local said = actions.beside_claude({ working = false, offer = { step = "build it" } })
    assert.is_truthy(said:find("Ctrl-N build it", 1, true))
    assert.is_truthy(said:find("Ctrl-Q go back", 1, true))
  end)

  it("counts down and says how to stay", function()
    local said = actions.beside_claude({ working = false, offer = { step = "build it", left = 3 } })
    assert.is_truthy(said:find("build it, by itself in 3 s", 1, true))
    assert.is_truthy(said:find("Any other key stay", 1, true))
  end)
end)

describe("the panel", function()
  local select, feed, shown, answer, fed

  before_each(function()
    select, feed, fed = vim.ui.select, vim.api.nvim_feedkeys, nil
    shown, answer = nil, nil
    rawset(vim.ui, "select", function(steps, _, cb)
      shown, answer = steps, cb
    end)
    rawset(vim.api, "nvim_feedkeys", function(keys)
      fed = keys
    end)
    require("yggdrasil.next").open()
    assert.is_true(vim.wait(8000, function()
      return shown ~= nil
    end, 10))
  end)

  after_each(function()
    rawset(vim.ui, "select", select)
    rawset(vim.api, "nvim_feedkeys", feed)
  end)

  it("runs only the step Malenia chose", function()
    assert.is_nil(fed)
    local step = shown[#shown]
    answer(step)
    assert.equal(vim.keycode("<leader>" .. step.press), fed)
  end)

  it("runs nothing when she leaves it", function()
    answer(nil)
    assert.is_nil(fed)
  end)
end)

describe("what wakes the next command", function()
  it("is every event it names, saves and test runs included", function()
    require("yggdrasil.next").setup()
    for _, event in ipairs({ "BufEnter", "BufWritePost", "FocusGained", "TermClose" }) do
      local found = vim.api.nvim_get_autocmds({ group = "yggdrasil_next", event = event })
      assert.equal(1, #found, event)
    end
    for _, name in ipairs({ "Committed", "Published", "TrialFailed", "TodayChanged" }) do
      local found = vim.api.nvim_get_autocmds({
        group = "yggdrasil_next",
        event = "User",
        pattern = "Yggdrasil" .. name,
      })
      assert.equal(1, #found, name)
    end
    vim.api.nvim_del_augroup_by_name("yggdrasil_next")
  end)
end)

describe("the state of a clone", function()
  it("counts what Claire left and what staging has ahead", function()
    local found = actions.status(table.concat({
      "# branch.oid abc",
      "# branch.head feature/HAL-1-vows",
      "# branch.upstream origin/feature/HAL-1-vows",
      "# branch.ab +2 -1",
      "1 .M N... 100644 100644 100644 a b vows.lua",
      "u UU N... 100644 100644 100644 100644 a b c ring.lua",
      "? letter.md",
    }, "\n"))
    assert.same({
      branch = "feature/HAL-1-vows",
      changes = 3,
      conflicts = 1,
      ahead = 0,
      unpushed = 0,
      behind = 1,
    }, found)
    assert.is_nil(actions.status("# branch.head (detached)"))
  end)

  it("does not count what a commit always leaves out", function()
    local found = assert(actions.status(table.concat({
      "# branch.head feature/HAL-1-vows",
      "? .env.local",
      "? logs/hunk.log",
      '? "love\\tnote.log"',
      "1 .M N... 100644 100644 100644 a b tracked.log",
    }, "\n")))
    assert.equal(1, found.changes)
  end)

  it("is read from git with the commits its base lacks", function()
    local dir = vim.fn.tempname()
    local function git(...)
      local argv =
        { "git", "-C", dir, "-c", "user.name=Inde", "-c", "user.email=inde@graceful.love" }
      assert.equal(0, vim.system(vim.list_extend(argv, { ... })):wait().code)
    end
    vim.fn.mkdir(dir, "p")
    git("init", "-q", "-b", "staging")
    git("commit", "-q", "--allow-empty", "-m", "Start")
    git("update-ref", "refs/remotes/origin/staging", "HEAD")
    git("switch", "-qc", "feature/HAL-1-vows")
    git("commit", "-q", "--allow-empty", "-m", "Vow")
    git("update-ref", "refs/remotes/origin/feature/HAL-1-vows", "HEAD")
    git("commit", "-q", "--allow-empty", "-m", "Ring")
    local found
    require("yggdrasil.next.place").read(dir, function(state)
      found = state
    end)
    assert.is_true(vim.wait(8000, function()
      return found ~= nil
    end, 10))
    assert.equal("staging", found.base)
    assert.equal(2, found.ahead)
    assert.equal(1, found.unpushed)
    -- a made up remote, so GitHub cannot say whether it has a PR
    assert.is_true(found.pull_unknown)
    assert.equal("pp", first({ repo = found }).press)
    vim.fn.delete(dir, "rf")
  end)
end)
