local actions = require("yggdrasil.agents.actions")

describe("agent observations", function()
  it("records that Claire's Claude turn ended without claiming a completed task", function()
    local event = assert(actions.claude({ hook = "Stop", session = "claire-1", reply = "private" }))
    assert.equal("turn ended", event.status)
    assert.equal("hook", event.source)
    assert.is_nil(event.reply)
  end)

  it("keeps Malenia's Codex result a report", function()
    local event = assert(actions.result({
      provider = "Codex",
      run = "malenia-2",
      skill = "pr-review",
      status = "completed",
      verdict = "approve",
    }))
    assert.equal("reported", event.source)
    assert.equal("completed", event.status)
    assert.is_nil(event.verdict)
  end)

  it("ignores incomplete and unrecognized observations", function()
    assert.is_nil(actions.claude({ hook = "Stop" }))
    assert.is_nil(
      actions.result({ provider = "Codex", run = "inde", skill = "pr-review", status = "approved" })
    )
  end)

  it("replaces the last observation for a session and bounds history", function()
    local history = { { key = "claire", status = "open" }, { key = "inde" } }
    local saved = actions.record(history, { key = "claire", status = "closed" }, 2)
    assert.equal(2, #saved)
    assert.equal("closed", saved[1].status)
    assert.equal("open", history[1].status)
    saved = actions.record(saved, { key = "malenia" }, 2)
    assert.equal("claire", saved[2].key)
  end)
end)

describe("terminal observation", function()
  it("keeps Inde's reported result after a terminal repaint", function()
    local results = require("yggdrasil.workbench.results")
    local run = results.request("test-plan", "Codex", "haligtree")
    local buf = vim.api.nvim_create_buf(false, true)
    local seen
    local autocmd = vim.api.nvim_create_autocmd("User", {
      pattern = "YggdrasilSkillResult",
      callback = function(ev)
        seen = ev.data
      end,
    })
    results.watch(buf, "haligtree")
    results.watch(buf, "haligtree")
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
      'YGG_RESULT {"run":"' .. run .. '","skill":"test-plan","status":"completed"}',
    })
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "Terminal repainted" })
    local found = vim.wait(1000, function()
      return seen ~= nil
    end)
    vim.api.nvim_del_autocmd(autocmd)
    vim.api.nvim_buf_delete(buf, { force = true })
    assert.is_true(found)
    assert.equal(run, seen.run)
  end)
end)
