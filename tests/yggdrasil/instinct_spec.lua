local actions = require("yggdrasil.instinct.actions")
local campaign = require("yggdrasil.campaign.actions")
local memory = require("yggdrasil.instinct.memory")
local settings = require("yggdrasil.settings.actions")

describe("Instinct", function()
  it("keeps typed letters out of a mouse selection", function()
    local mode = assert(actions.selection("s"))
    local rows = actions.choose(mode, { counts = {}, profile = "experienced" })
    assert.equals("BS", rows[1].key)
    assert.equals("Ctrl-C", rows[2].key)
  end)
  it("teaches native commands in block visual mode", function()
    local rows = actions.choose(assert(actions.selection("\22")), { counts = {} })
    assert.equals("y", rows[1].key)
  end)
  it("orders by use without showing familiar keys", function()
    local rows = actions.choose("visual", {
      counts = { y = 8, d = 4 },
      profile = "experienced",
      available = function(key)
        return key ~= "␣ aos"
      end,
    })
    assert.equals(2, #rows)
    assert.equals("BS", rows[1].key)
  end)
  it("reminds an apprentice longer", function()
    local rows = actions.choose("copied", { counts = { p = 49, P = 50 }, profile = "apprentice" })
    assert.equals(1, #rows)
    assert.equals("p", rows[1].key)
  end)
  it("keeps milestones for master", function()
    assert.same({}, actions.choose("modified", { profile = "master", counts = {} }))
    assert.equals(
      2,
      #actions.choose("committed", { profile = "master", counts = {}, milestone = true })
    )
  end)
  it("allows manual hints when automatic hints are off", function()
    local opts = { profile = "off", counts = {}, milestone = true }
    assert.same({}, actions.choose("published", opts))
    opts.manual = true
    assert.equals(2, #actions.choose("published", opts))
  end)
  it("respects quiet profiles", function()
    for _, profile in ipairs({ "focus", "pairing", "battery" }) do
      assert.is_false(settings.PROFILES[profile].switches.instinct)
    end
  end)
  it("keeps only known counters in memory", function()
    memory.record("Claire's anniversary playlist")
    assert.is_nil(memory.counts["Claire's anniversary playlist"])
  end)
  it("suggests one jump per run", function()
    local _, count, kind = actions.steps("j", 9, "j")
    assert.equals("down", kind)
    local _, _, again = actions.steps("j", count, "j")
    assert.is_nil(again)
  end)
  it("starts over when direction changes", function()
    local _, count = actions.steps("j", 9, "k")
    assert.equals(1, count)
  end)
  it("skips occupied rows and the cursor", function()
    local row, left = actions.place(2, 10, 100, 34, function(y)
      return y == 1
    end)
    assert.equals(1, row)
    assert.equals(66, left)
  end)
  it("leaves a dense buffer alone", function()
    local row = actions.place(0, 3, 80, 50, function()
      return false
    end)
    assert.is_nil(row)
  end)
end)

describe("Instinct and Campaign", function()
  local event = { root = "/notes", branch = "feature/playlist", kind = "quest", id = 12, rev = 2 }
  local q = { id = 12, rev = 2, stage = "plan", role = "triage" }
  it("suggests delegating a triage ticket", function()
    local nextq = vim.tbl_extend("force", q, { step = campaign.steps(q)[1] })
    assert.equals("Delegar", actions.quest(nextq)[1][2])
  end)
  it("asks for confirmation when the agent reports completion", function()
    local quest = { role = "implementation", stage = "analyze" }
    quest.step = campaign.steps(quest, "ticket-analyze · completed (reported)")[1]
    assert.equals("Registrar análisis", actions.quest(quest)[1][2])
  end)
  it("checks project, branch and revision before revealing a hint", function()
    assert.equals("quest", actions.follow(event, event.root, event.branch, q))
    assert.is_nil(actions.follow(event, "/songs", event.branch, q))
    assert.is_nil(actions.follow(event, event.root, "main", q))
    assert.is_nil(actions.follow(event, event.root, event.branch, { id = 12, rev = 3 }))
    assert.is_nil(actions.follow(event, event.root, event.branch, { id = 14, rev = 2 }))
  end)
  it("leaves PR preparation out of a triage task", function()
    local commit = { kind = "committed", root = "/notes" }
    assert.equals("quest", actions.follow(commit, event.root, event.branch, q))
    assert.equals(
      "committed",
      actions.follow(commit, event.root, event.branch, { role = "implementation" })
    )
  end)
end)
