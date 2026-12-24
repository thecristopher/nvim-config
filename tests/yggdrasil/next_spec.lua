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
  return actions.guess(facts)[1]
end

describe("the next command", function()
  it("follows Inde's work from the edit to the merge", function()
    local function keys(fields, more)
      return first(vim.tbl_extend("force", { repo = repo(fields) }, more or {})).keys
    end
    assert.equal("Space w", keys({ changes = 1 }, { modified = true }))
    assert.equal("Space pc", keys({ changes = 2 }))
    assert.equal("Space TT", keys({ changes = 2 }, { trial = "failed" }))
    assert.equal("Space pp", keys({ ahead = 1 }))
    local open = { state = "OPEN", number = 7 }
    assert.equal("Space pp", keys({ ahead = 2, unpushed = 1, pull = open }))
    assert.equal("pull", first({ repo = repo({ ahead = 2, pull = open }) }).act)
    assert.equal("Space gM", keys({ ahead = 2, pull = { state = "MERGED" } }))
  end)

  it("leads a ticket's commits to its PR or back to Claude", function()
    local quest = { key = "HAL-1", stage = "implement", left = 3 }
    local away = { { key = "HAL-1", step = "open its PR" } }
    local steps = actions.guess({ repo = repo({ ahead = 1 }), quest = quest, away = away })
    assert.equal("publish", steps[1].act)
    assert.is_truthy(steps[1].text:find("in 3 s, any key waits", 1, true))
    assert.equal(actions.OTHER, steps[2].keys)
    assert.equal("resume", steps[2].act)
    quest.left = nil
    assert.equal(
      actions.OTHER,
      actions.guess({ repo = repo({ ahead = 1 }), quest = quest })[2].keys
    )
    local pull = { state = "OPEN", number = 7 }
    local update = actions.guess({
      repo = repo({ ahead = 2, unpushed = 1, pull = pull }),
      quest = { key = "HAL-1", stage = "review" },
    })
    assert.equal("publish", update[1].act)
    assert.is_truthy(update[1].text:find("update the PR", 1, true))
  end)

  it("asks for a branch before a commit on staging, and for conflicts before anything", function()
    assert.equal("Space gN", first({ repo = repo({ branch = "staging", changes = 1 }) }).keys)
    assert.equal("Space ps", first({ repo = repo({ changes = 3, conflicts = 1 }) }).keys)
    assert.equal("Space gj", first({ repo = repo({ branch = "staging", behind = 4 }) }).keys)
  end)

  it("never asks to commit what Claude is still building", function()
    local facts = { builder = "HAL-1", repo = repo({ changes = 3 }) }
    assert.equal("builder", first(facts).act)
  end)

  it("puts a Claude that needs Inde first", function()
    local facts = { away = { { key = "HAL-1", step = "open its PR" } }, modified = true }
    assert.equal("HAL-1: open its PR", first(facts).text)
    facts.away = { { key = "HAL-1" } }
    assert.equal("answer HAL-1", first(facts).text)
  end)

  it("counts down beside Claude and says how to stay", function()
    local steps = actions.guess({
      claude = { key = "HAL-1", working = false, offer = { step = "build it", left = 3 } },
    })
    assert.equal("build it, by itself in 3 s", steps[1].text)
    assert.equal("Any other key", steps[2].keys)
    assert.equal("Ctrl-Q", steps[3].keys)
  end)

  it("always has something to say", function()
    assert.equal("Space jh", first({}).keys)
    assert.equal("Enter", first({ hud = true }).keys)
    assert.equal(
      "resume",
      first({ repo = repo(), quest = { key = "HAL-1", stage = "implement" } }).act
    )
    assert.equal("Space pn", first({ repo = repo(), campaign = "HAL-1: analyze ticket" }).keys)
  end)
end)

describe("the next command in the bar", function()
  local step = { keys = "Space pc", text = "commit 2 files" }

  it("says as much as the other pieces leave room for", function()
    assert.equal("Space pc commit 2 files", actions.fit(step, 40))
    assert.equal("Space pc", actions.fit(step, 20))
    assert.equal("", actions.fit(step, 8))
    assert.equal("", actions.fit(nil, 40))
  end)

  it("always shows the seconds before Inde's PR opens by itself", function()
    assert.equal("Space pc commit 2 files", actions.fit(step, 0, true))
  end)

  it("finds the room in the widest gap", function()
    assert.equal(6, actions.room(" STANCE  vows.lua      17:2 "))
    assert.equal(0, actions.room("full"))
  end)

  it("leaves no piece out of the bar for it", function()
    local before = vim.o.statusline
    vim.o.statusline = "Malenia%=" .. ("r"):rep(vim.o.columns - 9)
    assert.equal("", require("yggdrasil.next").statusline())
    vim.o.statusline = before
  end)

  it("tells every step over a Claude", function()
    local steps = actions.guess({
      claude = { key = "HAL-1", working = false, offer = { step = "build it" } },
    })
    local sentence = actions.sentence(steps)
    assert.is_truthy(sentence:find("Ctrl-N build it", 1, true))
    assert.is_truthy(sentence:find("Ctrl-Q go back", 1, true))
  end)
end)

describe("what wakes the next command", function()
  it("is every event it names, saves and test runs included", function()
    require("yggdrasil.next").setup()
    for _, event in ipairs({ "BufEnter", "InsertLeave", "BufWritePost", "FocusGained", "TermClose" }) do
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
  it("counts what Claire left and what is not pushed", function()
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
      unpushed = 2,
      behind = 1,
    }, found)
    assert.is_nil(actions.status("# branch.head (detached)"))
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
    local found
    require("yggdrasil.next.place").read(dir, function(state)
      found = state
    end)
    assert.is_true(vim.wait(8000, function()
      return found ~= nil
    end, 10))
    assert.equal("staging", found.base)
    assert.equal(1, found.ahead)
    assert.equal("Space pp", first({ repo = found }).keys)
    vim.fn.delete(dir, "rf")
  end)
end)
