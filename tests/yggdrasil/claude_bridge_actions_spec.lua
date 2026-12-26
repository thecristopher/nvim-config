local bridge = require("yggdrasil.claude_ui.actions.bridge")

describe("a helper", function()
  it("is told the same way under its old name and its new one", function()
    for _, tool in ipairs({ "Task", "Agent" }) do
      local event = assert(bridge.payload("PreToolUse", {
        tool_name = tool,
        tool_input = { description = "Find Inde's letter", subagent_type = "Explore" },
      }))
      assert.equal("Task", event.tool)
      assert.equal("Explore", event.agent)
    end
  end)
end)

describe("payload", function()
  it("tells the editor where Claude's edit landed on Inde's love letter", function()
    local event = assert(bridge.payload("PostToolUse", {
      session_id = "haligtree-1",
      permission_mode = "acceptEdits",
      tool_name = "Edit",
      tool_input = {
        file_path = "/letters/inde.md",
        old_string = "Dear",
        new_string = "Dearest Inde",
      },
      tool_response = { structuredPatch = { { newStart = 12, newLines = 3, lines = { "x" } } } },
    }))
    assert.same({
      hook = "PostToolUse",
      session = "haligtree-1",
      mode = "acceptEdits",
      tool = "Edit",
      file = "/letters/inde.md",
      texts = { "Dearest Inde" },
      ranges = { { start = 12, count = 3 } },
    }, event)
  end)

  it("never ships a whole file Claire wrote, only its path", function()
    local event = assert(bridge.payload("PreToolUse", {
      tool_name = "Write",
      tool_input = { file_path = "/terrasave/date.md", content = string.rep("x", 50000) },
    }))
    assert.equal("/terrasave/date.md", event.file)
    assert.is_nil(event.content)
    assert.is_nil(event.texts)
  end)

  it("clips a long replacement so the socket stays light", function()
    local event = assert(bridge.payload("PreToolUse", {
      tool_name = "Edit",
      tool_input = { file_path = "/a.lua", new_string = string.rep("r", 5000) },
    }))
    assert.equal(bridge.MAX_TEXT, #event.texts[1])
  end)

  it("keeps every replacement of a MultiEdit on the anniversary playlist", function()
    local event = assert(bridge.payload("PreToolUse", {
      tool_name = "MultiEdit",
      tool_input = {
        file_path = "/playlist.md",
        edits = { { new_string = "Malenia's song" }, { new_string = "Inde's song" } },
      },
    }))
    assert.same({ "Malenia's song", "Inde's song" }, event.texts)
  end)

  it("reads Malenia's quest off a TodoWrite", function()
    local event = assert(bridge.payload("PostToolUse", {
      tool_name = "TodoWrite",
      tool_input = {
        todos = {
          { content = "Book the table for two", status = "completed" },
          { content = "Write the love note", status = "in_progress" },
        },
      },
    }))
    assert.same({
      { content = "Book the table for two", status = "completed" },
      { content = "Write the love note", status = "in_progress" },
    }, event.todos)
  end)

  it("names the helper Claire sent and what for", function()
    local event = assert(bridge.payload("PreToolUse", {
      tool_name = "Task",
      tool_input = { description = "Find Leon's notes", subagent_type = "Explore" },
    }))
    assert.equal("Find Leon's notes", event.label)
    assert.equal("Explore", event.agent)
  end)

  it("ignores the tools the panel does not follow", function()
    assert.is_nil(bridge.payload("PreToolUse", { tool_name = "Read" }))
  end)

  it("passes the turn's start and end through", function()
    assert.equal("Stop", bridge.payload("Stop", { session_id = "s" }).hook)
    assert.equal("UserPromptSubmit", bridge.payload("UserPromptSubmit", {}).hook)
  end)

  it("says whether a compaction was asked for or forced", function()
    assert.equal("auto", bridge.payload("PreCompact", { trigger = "auto" }).trigger)
  end)

  it("stays quiet on hooks nobody listens to", function()
    assert.is_nil(bridge.payload("Notification", {}))
  end)
end)

describe("Bash", function()
  it("carries the command and what Claude's push and PR did for Claire", function()
    local event = assert(bridge.payload("PostToolUse", {
      tool_name = "Bash",
      tool_input = { command = "gh pr create --fill", description = "Open the PR" },
      tool_response = {
        stdout = "",
        gitOperation = {
          push = { branch = "feature/anniversary" },
          pr = { number = 893, url = "https://example.invalid/pull/893", action = "created" },
        },
      },
    }))
    assert.equal("gh pr create --fill", event.command)
    assert.same({
      push = "feature/anniversary",
      pr = { number = 893, action = "created", url = "https://example.invalid/pull/893" },
    }, event.git)
  end)

  it("marks a commit and ignores a git field it does not know", function()
    local event = assert(bridge.payload("PostToolUse", {
      tool_name = "Bash",
      tool_input = { command = "git commit -m note" },
      tool_response = { gitOperation = { commit = { sha = "abc" }, rebase = true } },
    }))
    assert.same({ commit = true }, event.git)
  end)

  it("reads the exit code of a red suite Malenia ran", function()
    local event = assert(bridge.payload("PostToolUseFailure", {
      tool_name = "Bash",
      tool_input = { command = "npm test" },
      error = "Exit code 1\nFAIL love-notes.spec.ts",
    }))
    assert.equal("PostToolUseFailure", event.hook)
    assert.equal("npm test", event.command)
    assert.equal(1, event.exit)
  end)

  it("lets an interrupted command or another tool's failure pass", function()
    assert.is_nil(bridge.payload("PostToolUseFailure", { tool_name = "Bash", is_interrupt = true }))
    assert.is_nil(bridge.payload("PostToolUseFailure", { tool_name = "Edit" }))
  end)
end)

describe("context_used", function()
  it("reads the percent Claude Code reports", function()
    assert.equal(0.42, bridge.context_used({ context_window = { used_percentage = 42 } }))
  end)

  it("works it out from the tokens when no percent is given", function()
    local data = {
      context_window = {
        context_window_size = 200000,
        current_usage = { input_tokens = 50000, cache_read_input_tokens = 50000 },
      },
    }
    assert.equal(0.5, bridge.context_used(data))
  end)

  it("says nothing when the statusline does not know", function()
    assert.is_nil(bridge.context_used({}))
  end)
end)

describe("usage_from_tail", function()
  it("reads the last usage in Claire's transcript", function()
    local tail = table.concat({
      '{"message":{"usage":{"input_tokens":1000}}}',
      '{"type":"user"}',
      '{"message":{"usage":{"input_tokens":20000,"cache_read_input_tokens":80000}}}',
      "",
    }, "\n")
    assert.equal(0.5, bridge.usage_from_tail(tail, 200000))
  end)

  it("skips a line cut in half at the start of the tail", function()
    local tail = 'usage":{"input_tokens":9}}}\n{"message":{"usage":{"input_tokens":2000}}}'
    assert.equal(0.01, bridge.usage_from_tail(tail, 200000))
  end)
end)

describe("window_for", function()
  it("gives the long context models their million", function()
    assert.equal(bridge.LONG_WINDOW, bridge.window_for("claude-opus[1m]"))
    assert.equal(bridge.DEFAULT_WINDOW, bridge.window_for("claude-opus"))
  end)
end)

describe("status", function()
  it("carries the model, the cost and the lines of Inde's session", function()
    local event = assert(bridge.status({
      session_id = "s",
      model = { display_name = "Opus" },
      cost = { total_cost_usd = 1.5, total_lines_added = 40, total_lines_removed = 2 },
    }, 0.3))
    assert.equal("Status", event.hook)
    assert.equal("Opus", event.model)
    assert.equal(1.5, event.cost)
    assert.equal(40, event.lines_added)
    assert.equal(0.3, event.context)
  end)
end)

describe("skills", function()
  it("tells which skill Claude loaded for Claire's ticket", function()
    local event = assert(bridge.payload("PreToolUse", {
      tool_name = "Skill",
      tool_input = { skill = "ticket-analyze", args = "SPLT-2621" },
    }))
    assert.equal("ticket-analyze", event.skill)
    assert.equal("SPLT-2621", event.args)
  end)

  it("reads a skill typed as a slash command", function()
    local event = assert(bridge.payload("UserPromptSubmit", { prompt = "/pr-review 88" }))
    assert.equal("pr-review", event.skill)
    assert.equal("88", event.args)
  end)

  it("finds no skill in a plain prompt about Malenia's date", function()
    local event = assert(bridge.payload("UserPromptSubmit", { prompt = "plan a date for Malenia" }))
    assert.is_nil(event.skill)
  end)

  it("carries Claude's last answer on Stop", function()
    local event = assert(bridge.payload("Stop", { last_assistant_message = "Verdict: Approve" }))
    assert.equal("Verdict: Approve", event.reply)
  end)
end)

describe("reply_from_tail", function()
  it("reads the last answer from the end of the transcript", function()
    local tail = table.concat({
      vim.json.encode({ type = "user", message = { content = "review Inde's PR" } }),
      vim.json.encode({
        type = "assistant",
        message = { content = { { type = "text", text = "Verdict: Approve" } } },
      }),
    }, "\n")
    assert.equal("Verdict: Approve", bridge.reply_from_tail(tail))
  end)

  it("finds nothing in a transcript Claude never answered", function()
    assert.is_nil(bridge.reply_from_tail(vim.json.encode({ type = "user", message = {} })))
  end)
end)

describe("long skill reports", function()
  it("preserves the final result line even after a large report", function()
    local marker = 'YGG_RESULT {"skill":"pr-review","status":"blocked"}'
    local event = bridge.payload(
      "Stop",
      { last_assistant_message = ("x"):rep(bridge.MAX_REPLY) .. "\n" .. marker }
    )
    assert.equal(marker, assert(event).reply)
  end)
end)
