local ci = require("yggdrasil.ci.actions")
local memory = require("yggdrasil.voice.studio.memory")
local preview = require("yggdrasil.hud.preview")
local cue = require("yggdrasil.voice.cue")
local queue = require("yggdrasil.queue.actions")

describe("branch checks", function()
  local function run(name, result, sha)
    return {
      workflowName = name,
      headSha = sha or "a",
      status = result and "completed" or "queued",
      conclusion = result,
      url = name,
    }
  end
  it("selects the failing workflow for the checked out revision", function()
    local runs = { run("test", "failure", "b"), run("format", "success"), run("types", "failure") }
    local failed = assert(ci.parse(vim.json.encode(runs), "a"))
    assert.equal("types", failed.url)
    assert.equal(2, #failed.details)
  end)
  it("waits for all checks and ignores superseded attempts", function()
    local runs = { run("test"), run("test", "failure"), run("format", "success") }
    assert.equal("running", ci.parse(vim.json.encode(runs), "a").state)
    assert.is_nil(ci.parse(vim.json.encode(runs), "c"))
  end)
  it("keeps approvals behind running or unavailable checks", function()
    local date = "2026-12-21T12:00:00Z"
    local pr = {
      number = 8,
      branch = "feature/letter",
      title = "Letter for Claire",
      repo = "a/b",
      url = "u",
      review = "APPROVED",
      updated = date,
    }
    local function move()
      local rows = queue.build(
        { pulls = { pr } },
        { now = assert(queue.epoch(date)), today = "2026-12-21" }
      )
      return rows[1].move.kind
    end
    assert.equal("checks", move())
    pr.ci = "running"
    assert.equal("checks", move())
    pr.ci = "passed"
    assert.equal("merge", move())
    pr.stale = true
    assert.equal("checks", move())
    pr.stale = false
    pr.review = "REVIEW_REQUIRED"
    assert.equal("waiting", move())
    pr.review = "CHANGES_REQUESTED"
    assert.equal("changes", move())
  end)
end)

describe("one revision across the HUD", function()
  it("keeps the log and review together when a cached approval is behind", function()
    local date = "2026-12-21T12:00:00Z"
    local pr = {
      number = 11,
      branch = "feature/letter",
      title = "Letter for Claire",
      repo = "a/b",
      url = "u",
      sha = "ab",
      review = "CHANGES_REQUESTED",
      ci = "passed",
      updated = date,
    }
    local run =
      { branch = pr.branch, sha = pr.sha, state = "failed", url = "log", workflow = "Tests" }
    local rows = queue.build(
      { pulls = { pr }, run = run },
      { now = assert(queue.epoch(date)), today = "2026-12-21" }
    )
    assert.equal(1, #rows)
    assert.equal("ci", rows[1].move.kind)
    assert.is_true(vim.tbl_contains(rows[1].why, "Changes requested on #11"))
  end)
end)

describe("project memories", function()
  local role = {
    franchise = "elden",
    character = "Malenia",
    region = { name = "haligtree" },
    takes = { ci_failed = {}, ci_passed = {} },
  }
  after_each(function()
    memory.clear()
  end)
  it("retains recovery across sessions without exposing repository names", function()
    memory.note(role, "ci_failed")
    memory.note(role, "ci_passed")
    local notes = memory.recall(role, {})
    assert.truthy(notes:match("ci_passed.*ci_failed"))
    assert.is_nil(notes:find(vim.fn.getcwd(), 1, true))
    assert.equal("", memory.recall(vim.tbl_extend("force", role, { character = "Rennala" }), {}))
    assert.is_true(memory.clear())
    assert.equal("", memory.recall(role, {}))
  end)
  it("never learns arbitrary lines", function()
    memory.note(role, "untrusted input")
    assert.equal("", memory.recall(role, {}))
  end)
end)

describe("HUD previews", function()
  it("ignores stale callbacks and releases the cache on close", function()
    local finish
    preview.show(function(done)
      finish = done
    end, function()
      error("stale")
    end)
    preview.clear()
    finish({})
  end)
  it("reuses an asynchronous Git reply without sharing mutable lines", function()
    local lines
    local args = { "--version" }
    local function read()
      preview.read(vim.fn.getcwd(), args, function(result)
        lines = result
      end)
    end
    read()
    assert.is_nil(lines)
    assert.is_true(vim.wait(3000, function()
      return lines ~= nil
    end))
    assert.truthy(lines[1]:match("git version"))
    lines[1] = ""
    read()
    assert.truthy(lines[1]:match("git version"))
    preview.clear()
  end)
end)

describe("expression cues", function()
  it("ignores leading and late silence", function()
    assert.equal(460, cue.pause("silence_start: 0.01\nsilence_start: 0.46"))
    assert.is_nil(cue.pause("silence_start: 2.5"))
  end)
  it("resolves six distinct layers and a base for every new expression", function()
    local assets = require("yggdrasil.voice.motion.assets")
    for _, id in ipairs({ "aelith", "magik", "shadowheart" }) do
      for _, face in ipairs({ "teasing", "ahem", "daydreaming" }) do
        local sheet = assets.inspect("images/companions/" .. id .. "/" .. face .. ".png")
        assert.is_true(sheet.ready)
        assert.equal(7, sheet.count)
        local seen = {}
        for _, file in pairs(sheet.frames) do
          local bytes = assert(io.open(file, "rb"))
          local data = bytes:read("*a")
          bytes:close()
          assert.is_nil(seen[data])
          seen[data] = true
        end
      end
    end
  end)
end)
