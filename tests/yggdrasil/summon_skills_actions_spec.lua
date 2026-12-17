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
