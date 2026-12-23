local actions = require("yggdrasil.campaign.actions")
describe("campaign", function()
  it("guides a confirmed implementation through verification and publication", function()
    local function next_step(stage, report)
      return actions.guide(actions.steps({ stage = stage, role = "implementation" }, report)[1])
    end
    assert.equal("ticket-analyze", next_step("analyze"))
    assert.equal("ticket-implement", next_step("plan"))
    assert.equal("ticket-verify", next_step("verify"))
    assert.equal("Trial", next_step("verify", "ticket-verify · completed (reported)"))
    assert.equal("<leader>pc", next_step("commit"))
    assert.equal("<leader>pp", next_step("publish"))
  end)
  it("recognizes unambiguous branch tickets", function()
    assert.equal("DEV-42", actions.ticket("feat/dev-42/foo"))
    assert.is_nil(actions.ticket("feat/DEV-4/DEV-5"))
    assert.is_false(actions.matches({ ticket = "DEV-42", branch = "fix/DEV-2" }, "fix/DEV-2"))
  end)
  it("keeps private notes and handoff names out of draft context", function()
    local text = actions.context({
      ticket = "DEV-42",
      notes = "private-note",
      owner = "Hakim",
      summary = "criteria",
    })
    assert.is_truthy(text:find("criteria"))
    assert.is_nil(text:find("private%-note"))
    assert.is_nil(text:find("Hakim"))
  end)
  it("offers delegation after analysis and review without implementation", function()
    assert.is_true(vim.tbl_contains(actions.steps({ stage = "plan" }), "Delegate"))
    assert.is_false(vim.tbl_contains(actions.steps({ stage = "review" }), "Implement"))
  end)
end)
