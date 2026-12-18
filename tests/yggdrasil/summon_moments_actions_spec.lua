local moments = require("yggdrasil.summon.actions.moments")
local voice = require("yggdrasil.voice.actions")

local LONG = 20000

local function idle_after(turn)
  return { phase = "idle", last_turn = turn }
end

describe("is_test", function()
  it("knows the suites Claire runs", function()
    assert.is_true(moments.is_test("npm test"))
    assert.is_true(moments.is_test("cd app && npx vitest run src/love-notes"))
    assert.is_true(moments.is_test("python -m pytest -q tests/test_dates.py"))
    assert.is_true(moments.is_test("./scripts/test.sh"))
  end)

  it("ignores a command that only mentions a test file", function()
    assert.is_false(moments.is_test("cat jest.config.js"))
    assert.is_false(moments.is_test("git log --oneline"))
    assert.is_false(moments.is_test(nil))
  end)
end)

describe("todos_done", function()
  it("sees Inde's anniversary checklist get finished", function()
    local before = { { status = "completed" }, { status = "in_progress" } }
    local after = { { status = "completed" }, { status = "completed" } }
    assert.is_true(moments.todos_done(before, after))
  end)

  it("ignores a list that was already done or has one item", function()
    local done = { { status = "completed" }, { status = "completed" } }
    assert.is_false(moments.todos_done(done, done))
    assert.is_false(moments.todos_done({ { status = "pending" } }, { { status = "completed" } }))
  end)
end)

describe("detect", function()
  local busy = { phase = "running", crew = 0 }

  it("speaks about a finished skill before anything else", function()
    local after = { skill_done = { moment = "pr_reviewed", vars = { number = "7" } } }
    local found = moments.detect(busy, after, { hook = "Stop" }, LONG)
    assert.same({ moment = "pr_reviewed", vars = { number = "7" } }, found)
  end)

  it("says the PR Claude opened for Malenia's playlist, its number included", function()
    local event = {
      hook = "PostToolUse",
      tool = "Bash",
      git = {
        push = "feature/playlist",
        pr = { number = 42, action = "created", url = "https://example.invalid/pull/42" },
      },
    }
    local found = moments.detect(busy, busy, event, LONG)
    assert.same({
      moment = "claude_pr_opened",
      vars = { number = "42", url = "https://example.invalid/pull/42" },
    }, found)
  end)

  it("says the push when no PR was opened", function()
    local event = { hook = "PostToolUse", tool = "Bash", git = { push = "feature/dates" } }
    local found = moments.detect(busy, busy, event, LONG)
    assert.same({ moment = "claude_pushed", vars = { branch = "feature/dates" } }, found)
  end)

  it("says a commit, then a green suite", function()
    local commit = { hook = "PostToolUse", tool = "Bash", git = { commit = true } }
    assert.equal("claude_committed", moments.detect(busy, busy, commit, LONG).moment)
    local suite = { hook = "PostToolUse", tool = "Bash", command = "npm test" }
    assert.equal("claude_tests_passed", moments.detect(busy, busy, suite, LONG).moment)
  end)

  it("says a red suite and stays quiet on any other failed command", function()
    local red = { hook = "PostToolUseFailure", tool = "Bash", command = "pytest", exit = 1 }
    assert.equal("claude_tests_failed", moments.detect(busy, busy, red, LONG).moment)
    local grep = { hook = "PostToolUseFailure", tool = "Bash", command = "grep -r wesker" }
    assert.is_nil(moments.detect(busy, busy, grep, LONG))
  end)

  it("says the first scout of a turn, not every one after it", function()
    local task = { hook = "PreToolUse", tool = "Task" }
    assert.equal("claude_subagent", moments.detect(busy, busy, task, LONG).moment)
    assert.is_nil(moments.detect({ phase = "thinking", crew = 1 }, busy, task, LONG))
  end)

  it("wraps a long turn that ended well and calls out a failed one", function()
    local long = idle_after({ duration_ms = 30000, failed = false })
    assert.equal("claude_wrapped", moments.detect(busy, long, { hook = "Stop" }, LONG).moment)
    local short = idle_after({ duration_ms = 3000, failed = false })
    assert.is_nil(moments.detect(busy, short, { hook = "Stop" }, LONG))
    local failed = idle_after({ duration_ms = 3000, failed = true })
    assert.equal(
      "claude_failed",
      moments.detect(busy, failed, { hook = "StopFailure" }, LONG).moment
    )
  end)

  it("names only moments the voice knows", function()
    for _, moment in ipairs(moments.MOMENTS) do
      assert.is_true(
        vim.tbl_contains(voice.SPOKEN, moment) or vim.tbl_contains(voice.CLAUDE_WORK, moment),
        moment
      )
    end
  end)
end)

describe("outside", function()
  it("wraps only a long turn when Claude runs outside the editor", function()
    assert.equal("claude_wrapped", moments.outside({ hook = "Stop" }, true).moment)
    assert.is_nil(moments.outside({ hook = "Stop" }, false))
  end)

  it("reads what a command did, like in the editor", function()
    local event = { hook = "PostToolUse", tool = "Bash", git = { commit = true } }
    assert.equal("claude_committed", moments.outside(event, false).moment)
    assert.is_nil(moments.outside({ hook = "PreToolUse", tool = "Task" }, false))
  end)
end)

describe("speaks", function()
  it("keeps quiet about a small thing inside the calm", function()
    assert.is_false(moments.speaks("claude_committed", 1000, 1000 + moments.CALM_MS - 1))
    assert.is_true(moments.speaks("claude_committed", 1000, 1000 + moments.CALM_MS))
    assert.is_true(moments.speaks("claude_committed", nil, 5))
  end)

  it("says a failure, a call to answer and a finished skill right away", function()
    assert.is_true(moments.speaks("claude_tests_failed", 1000, 1001))
    assert.is_true(moments.speaks("claude_waiting", 1000, 1001))
    assert.is_true(moments.speaks("ticket_analyzed", 1000, 1001))
  end)
end)
