local skills = require("yggdrasil.summon.actions.skills")

local analysis = table.concat({
  "# SPLT-2621: Claire's anniversary note loses its photo",
  "",
  "## Recommended developer",
  "Main dev: **Inde** Navarrete, support: Leon, backup: Jill.",
  "",
  "## Priority",
  "Current priority Medium, recommended High: the note goes out on the anniversary.",
  "",
  "## Acceptance criteria",
  "- [ ] Malenia sees the photo",
}, "\n")

local function turn(extra)
  return vim.tbl_extend("force", { files = {}, edits = 0, failed = false }, extra or {})
end

describe("name", function()
  it("drops the plugin a skill comes from", function()
    assert.equal("pdf", skills.name("anthropic-skills:pdf"))
    assert.equal("ticket-analyze", skills.name("ticket-analyze"))
  end)

  it("knows no skill without a name", function()
    assert.is_nil(skills.name(""))
    assert.is_nil(skills.name(nil))
  end)
end)

describe("ticket", function()
  it("finds Claire's ticket key in the arguments", function()
    assert.equal("SPLT-2621", skills.ticket("analyze SPLT-2621 please"))
  end)

  it("finds no key in a plain love note", function()
    assert.is_nil(skills.ticket("dinner with Inde at eight"))
  end)
end)

describe("pr_number", function()
  it("reads the number from a link, a #number or a bare number", function()
    assert.equal("88", skills.pr_number("https://github.com/haligtree/letters/pull/88"))
    assert.equal("88", skills.pr_number("#88"))
    assert.equal("88", skills.pr_number(" 88 "))
  end)
end)

describe("priority", function()
  it("takes the priority the analysis recommends over the current one", function()
    assert.equal("high", skills.priority(analysis))
  end)

  it("says nothing when the analysis has no priority section", function()
    assert.is_nil(skills.priority("# A note for Malenia"))
  end)
end)

describe("developer", function()
  it("names Inde as the main developer", function()
    assert.equal("Inde", skills.developer(analysis))
  end)
end)

describe("verdict", function()
  it("hears changes requested before an approval", function()
    assert.equal("changes requested", skills.verdict("Verdict: Request changes, never approve"))
  end)

  it("hears Malenia's approval", function()
    assert.equal("approved", skills.verdict("Verdict: Approve"))
  end)
end)

describe("outcome", function()
  it("says what the analysis of Claire's ticket came up with", function()
    local said = skills.outcome({ name = "ticket-analyze", args = "SPLT-2621" }, turn(), analysis)
    assert.same({
      moment = "ticket_analyzed",
      vars = { ticket = "SPLT-2621", priority = "high", developer = "Inde" },
    }, said)
  end)

  it("waits for files to change before calling an implementation done", function()
    local run = { name = "ticket-implement", args = "SPLT-2621" }
    assert.is_nil(skills.outcome(run, turn(), "Here is the plan, shall I go on?"))
  end)

  it("counts the files Inde's implementation touched", function()
    local run = { name = "ticket-implement", args = "SPLT-2621" }
    local said = assert(skills.outcome(run, turn({ files = { "a.lua", "b.lua" }, edits = 3 }), ""))
    assert.same({ ticket = "SPLT-2621", files = "2 files" }, said.vars)
  end)

  it("tells the review's verdict on Leon's pull request", function()
    local said =
      assert(skills.outcome({ name = "pr-review", args = "88" }, turn(), "Verdict: Approve"))
    assert.same({ number = "88", verdict = "approved" }, said.vars)
  end)

  it("stays quiet once the skill was told, for a failed turn or a skill she ignores", function()
    assert.is_nil(skills.outcome({ name = "pr-review", done = true }, turn(), ""))
    assert.is_nil(skills.outcome({ name = "pr-review" }, turn({ failed = true }), ""))
    assert.is_nil(skills.outcome({ name = "pdf" }, turn(), ""))
  end)
end)

describe("portable skill results", function()
  local pr = { name = "pr-review", args = "#88" }
  local function result(data)
    return "Verdict: Approve\nYGG_RESULT " .. vim.json.encode(data)
  end

  it("requires a verdict field instead of guessing from prose", function()
    assert.is_nil(skills.verdict("I wouldn't approve it yet."))
    assert.equal(
      "comments only",
      skills.verdict("**Verdict:** Comment. I wouldn't approve it yet.")
    )
    assert.is_nil(skills.outcome(pr, turn(), "Which comments should I inspect?"))
  end)

  it("uses a complete matching result and rejects invalid or stale ones", function()
    local data = { skill = pr.name, status = "completed", pr = 88, verdict = "request_changes" }
    assert.equal("changes requested", skills.outcome(pr, turn(), result(data)).vars.verdict)
    for _, key in ipairs({ "status", "skill", "pr", "verdict" }) do
      assert.is_nil(
        skills.outcome(pr, turn(), result(vim.tbl_extend("force", data, { [key] = "invalid" })))
      )
    end
    data.pr = 89
    assert.is_nil(skills.outcome(pr, turn(), result(data)))
    assert.is_nil(skills.outcome(pr, turn(), "Verdict: Approve\nYGG_RESULT {"))
  end)

  it("keeps partial work quiet even after an edit", function()
    local run = { name = "ticket-implement", args = "DEV-1" }
    local edited = turn({ files = { "test.lua" }, edits = 1 })
    assert.is_nil(skills.outcome(run, edited, "Necesito una aclaración"))
    assert.is_nil(skills.outcome(run, edited, "Not ready to commit, avoid <leader>pc."))
    local done = result({ skill = run.name, ticket = run.args, status = "completed" })
    assert.equal("ticket_implemented", skills.outcome(run, edited, done).moment)
    for _, status in ipairs({ "waiting_confirmation", "running", "blocked", "cancelled", "failed" }) do
      assert.is_nil(
        skills.outcome(
          run,
          edited,
          result({ skill = run.name, ticket = run.args, status = status })
        )
      )
    end
  end)

  it("reads Spanish analyses and ignores incomplete replies", function()
    local run = { name = "ticket-analyze", args = "DEV-1" }
    local reply =
      "## Prioridad\nActual Medium, recomiendo High\n## Desarrollador recomendado\nPrincipal: Ana"
    assert.same(
      { ticket = run.args, priority = "high", developer = "Ana" },
      skills.outcome(run, turn(), reply).vars
    )
    assert.is_nil(skills.outcome(run, turn(), "¿Confirmas el alcance?"))
  end)
end)
