local quest = require("yggdrasil.quest.actions")
local queue = require("yggdrasil.queue.actions")
local campaign = require("yggdrasil.campaign.actions")

local INDE, CLAIRE = "inde-1", "claire-1"

local function ticket(status, assignee, category)
  return { status = status, assignee = assignee, category = category or "indeterminate" }
end

describe("a quest's first step", function()
  it("asks Inde who takes a ticket nobody planned", function()
    assert.equal("choose", quest.entry("To-Do", "new"))
    assert.equal("choose", quest.entry("Planning", "indeterminate"))
    assert.equal("choose", quest.entry("Refined", "indeterminate"))
  end)

  it("builds what is in progress and only shows what is past it", function()
    assert.equal("implement", quest.entry("In Progress", "indeterminate"))
    assert.equal("read", quest.entry("Code Review", "indeterminate"))
    assert.equal("read", quest.entry("Ready for QA/QC", "indeterminate"))
  end)
end)

describe("the end of an analysis", function()
  it("is Inde's once Jira has it In Progress under Inde's name", function()
    assert.equal("mine", quest.analyzed(ticket("In Progress", INDE), INDE))
  end)

  it("leaves Inde's hands once Claire has it, or it was closed", function()
    assert.equal("away", quest.analyzed(ticket("Refined", CLAIRE), INDE))
    assert.equal("away", quest.analyzed(ticket("Done", nil, "done"), INDE))
  end)

  it("is still open while the ticket waits in Planning", function()
    assert.is_nil(quest.analyzed(ticket("Planning", INDE), INDE))
    assert.is_nil(quest.analyzed(ticket("To-Do", nil, "new"), INDE))
  end)
end)

describe("a ticket that moved on", function()
  it("is over with QA or closed, not while Inde still has it", function()
    assert.is_true(quest.over(ticket("Ready for QA/QC", CLAIRE), INDE))
    assert.is_true(quest.over(ticket("Done", INDE, "done"), INDE))
    assert.is_false(quest.over(ticket("Ready for QA/QC", INDE), INDE))
    assert.is_false(quest.over(ticket("In Progress", CLAIRE), INDE))
  end)
end)

describe("a published PR", function()
  it("moves Inde's ticket to Code Review", function()
    assert.equal("move", quest.on_published(ticket("In Progress", INDE), INDE))
    assert.equal("keep", quest.on_published(ticket("Code Review", INDE), INDE))
  end)

  it("never drags a ticket back from QA nor touches Claire's", function()
    assert.is_nil(quest.on_published(ticket("QA/QC Passed", INDE), INDE))
    assert.is_nil(quest.on_published(ticket("In Progress", CLAIRE), INDE))
  end)

  it("takes only a transition that leaves no doubt", function()
    local review = { id = "4", to = { name = "Code Review" } }
    local done = { id = "7", to = { name = "Done" } }
    assert.equal("4", quest.transition({ transitions = { done, review } }, "Code Review"))
    assert.is_nil(quest.transition({ transitions = { review, review } }, "Code Review"))
    assert.is_nil(quest.transition(nil, "Code Review"))
  end)
end)

describe("the PRs of a quest", function()
  local merged = { state = "MERGED", base = "staging" }

  it("count as merged only when every one is", function()
    local open = { state = "OPEN", base = "main" }
    assert.equal("merged", quest.pulls_state({ merged, merged }))
    assert.equal("open", quest.pulls_state({ merged, open }))
    assert.equal("closed", quest.pulls_state({ merged, { state = "CLOSED", base = "main" } }))
    assert.equal("open", quest.pulls_state({}))
    assert.equal("staging", quest.base_of({ open, merged }))
  end)

  it("are kept once each", function()
    assert.same({ "a", "b" }, quest.with_pull(quest.with_pull({ "a" }, "b"), "a"))
  end)
end)

describe("a quest Jira took elsewhere", function()
  it("stops when the ticket left Inde's list or went back to planning", function()
    local record = { stage = "implement", at = 0 }
    local function listed(status)
      return { { key = "HAL-1", status = status, category = "indeterminate" } }
    end
    assert.is_true(quest.gone("HAL-1", record, {}))
    assert.is_true(quest.gone("HAL-1", record, listed("Planning")))
    assert.is_false(quest.gone("HAL-1", record, listed("In Progress")))
  end)
end)

describe("what each step asks Claude", function()
  it("always writes in Jira as Inde, never through the MCP", function()
    local record = { prs = { "https://github.com/haligtree/vows/pull/7" }, base = "staging" }
    for _, prompt in ipairs({
      quest.analyze_prompt("HAL-1", true),
      quest.analyze_prompt("HAL-1", false),
      quest.implement_prompt("HAL-1", { branch = "staging", base = "staging" }),
      quest.qa_prompt("HAL-1", record),
    }) do
      assert.is_truthy(prompt:find("jira_rest.sh", 1, true))
      assert.is_truthy(prompt:find("Never use the Atlassian MCP to write", 1, true))
    end
  end)

  it("waits for the staging deploy, and asks when the PR went elsewhere", function()
    local prs = { "https://github.com/haligtree/vows/pull/7" }
    local staging = quest.qa_prompt("HAL-1", { prs = prs, base = "staging" })
    local main = quest.qa_prompt("HAL-1", { prs = prs, base = "main" })
    assert.is_truthy(staging:find("then run scripts/notify_qa.sh", 1, true))
    assert.is_truthy(main:find("ask me when QA can test it", 1, true))
  end)

  it("draws the course with the step it is on", function()
    assert.equal("● Analyze  ● Implement  ◉ Review  ○ QA", quest.trail("review"))
  end)
end)

describe("a quest in the queue", function()
  local clock = { now = 0, today = "2026-12-23" }
  local issue = {
    key = "HAL-1",
    summary = "Vows",
    status = "In Progress",
    category = "indeterminate",
    due = "2026-12-20",
  }

  it("leads its ticket's row, a due date included", function()
    local rows = queue.build({
      issues = { issue },
      quests = { { ticket = "HAL-1", stage = "implement" } },
      courses = { ["HAL-1"] = { stage = "implement" } },
    }, clock)
    assert.equal(1, #rows)
    assert.equal(1, #rows[1].moves)
    assert.same({ kind = "course", key = "HAL-1", stage = "implement" }, rows[1].move)
    assert.is_truthy(rows[1].trail:find("◉ Implement", 1, true))
  end)

  it("comes first when Claude needs Inde's yes", function()
    local rows = queue.build({
      courses = {
        ["HAL-1"] = { stage = "implement" },
        ["HAL-2"] = { stage = "qa", waiting = true },
      },
    }, clock)
    assert.equal("HAL-2", rows[1].key)
    assert.equal(queue.BLOCKING, rows[1].lane)
  end)
end)

describe("the local progress of a quest", function()
  it("follows Inde to the ticket's branch only while it is being built", function()
    local q = { role = "implementation", stage = "implement", ticket = "HAL-1", branch = "staging" }
    assert.is_true(campaign.follows(q, "feature/HAL-1-vows"))
    assert.is_false(campaign.follows(q, "feature/HAL-2-roses"))
    assert.is_false(campaign.follows(false, "feature/HAL-1-vows"))
    q.stage = "publish"
    assert.is_false(campaign.follows(q, "feature/HAL-1-vows"))
  end)
end)
