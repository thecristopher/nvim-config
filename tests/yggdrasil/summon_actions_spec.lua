local actions = require("yggdrasil.summon.actions")

local function run(events, start)
  local state = start or actions.initial()
  local now = 0
  for _, event in ipairs(events) do
    now = now + 1000
    state = actions.reduce(state, event, event.at or now)
  end
  return state
end

describe("reduce", function()
  it("starts thinking when Inde sends Claude a prompt", function()
    local state = run({ { hook = "UserPromptSubmit" } })
    assert.equal("thinking", state.phase)
    assert.is_table(state.turn)
  end)

  it("edits while Claude writes Malenia's love note, and thinks again once it lands", function()
    local state = run({
      { hook = "UserPromptSubmit" },
      { hook = "PreToolUse", tool = "Edit", file = "/haligtree/note.md" },
    })
    assert.equal("editing", state.phase)
    state = run({ { hook = "PostToolUse", tool = "Edit", file = "/haligtree/note.md" } }, state)
    assert.equal("thinking", state.phase)
    assert.same({ "/haligtree/note.md" }, state.turn.order)
    assert.equal(1, state.turn.edits)
  end)

  it("runs while a command books Claire's date", function()
    local state = run({ { hook = "PreToolUse", tool = "Bash" } })
    assert.equal("running", state.phase)
  end)

  it("counts the helpers Claude sends and the ones that come back", function()
    local state = run({
      { hook = "UserPromptSubmit" },
      { hook = "PreToolUse", tool = "Task" },
      { hook = "PreToolUse", tool = "Task" },
      { hook = "SubagentStop" },
    })
    assert.equal(1, state.crew)
    assert.equal(2, state.turn.crew_peak)
  end)

  it("never counts fewer than zero helpers", function()
    assert.equal(0, run({ { hook = "SubagentStop" } }).crew)
  end)

  it("waits for Inde's answer on a permission request, and moves on after it", function()
    local state = run({ { hook = "PermissionRequest", tool = "Bash" } })
    assert.equal("waiting", state.phase)
    assert.equal("Bash", state.waiting_for)
    state = run({ { hook = "PostToolUse", tool = "Bash" } }, state)
    assert.equal("thinking", state.phase)
    assert.is_nil(state.waiting_for)
  end)

  it("compacts, and picks the turn back up when the session restarts from it", function()
    local state = run({ { hook = "UserPromptSubmit" }, { hook = "PreCompact" } })
    assert.equal("compacting", state.phase)
    assert.equal(1, state.compactions)
    state = run({ { hook = "SessionStart", source = "compact" } }, state)
    assert.equal("thinking", state.phase)
  end)

  it("keeps Claire's task list from TodoWrite", function()
    local todos = { { content = "Pick the restaurant", status = "pending" } }
    local state = run({ { hook = "PostToolUse", tool = "TodoWrite", todos = todos } })
    assert.same(todos, state.todos)
  end)

  it("closes the turn on Stop with what it touched and how long it took", function()
    local state = run({
      { hook = "UserPromptSubmit", at = 1000 },
      { hook = "PreToolUse", tool = "Edit", at = 2000 },
      { hook = "PostToolUse", tool = "Edit", file = "/a.lua", at = 3000 },
      { hook = "PreToolUse", tool = "Bash", at = 4000 },
      { hook = "Stop", at = 31000 },
    })
    assert.equal("idle", state.phase)
    assert.is_nil(state.turn)
    assert.equal(30000, state.last_turn.duration_ms)
    assert.same({ "/a.lua" }, state.last_turn.files)
    assert.same(
      { { name = "Bash", count = 1 }, { name = "Edit", count = 1 } },
      state.last_turn.tools
    )
    assert.is_false(state.last_turn.failed)
  end)

  it("marks a turn that died", function()
    local state = run({ { hook = "UserPromptSubmit" }, { hook = "StopFailure" } })
    assert.is_true(state.last_turn.failed)
  end)

  it("reads the permission mode off every event", function()
    local state = run({ { hook = "UserPromptSubmit", mode = "plan" } })
    assert.equal("plan", state.mode)
    state = run({ { hook = "PreToolUse", tool = "Edit", mode = "acceptEdits" } }, state)
    assert.equal("accept", state.mode)
  end)

  it("keeps what the statusline says without moving the phase", function()
    local state = run({
      { hook = "UserPromptSubmit" },
      { hook = "Status", model = "Opus", cost = 0.5, context = 0.25 },
    })
    assert.equal("thinking", state.phase)
    assert.equal("Opus", state.status.model)
    assert.equal(0.25, state.status.context)
  end)

  it("leaves the state before an event untouched", function()
    local before = actions.initial()
    actions.reduce(before, { hook = "UserPromptSubmit" }, 1)
    assert.equal("idle", before.phase)
  end)

  it("ignores an event it does not know", function()
    local before = actions.initial()
    assert.equal(before, actions.reduce(before, { hook = "Elsewhere" }, 1))
  end)
end)

describe("worth_a_card", function()
  it("deals a card for a long turn, or one that failed", function()
    assert.is_true(actions.worth_a_card({ duration_ms = 30000, failed = false }, 20000))
    assert.is_true(actions.worth_a_card({ duration_ms = 1000, failed = true }, 20000))
    assert.is_false(actions.worth_a_card({ duration_ms = 1000, failed = false }, 20000))
    assert.is_false(actions.worth_a_card(nil, 20000))
  end)
end)

describe("mode_key", function()
  it("names the sigil for each permission mode", function()
    assert.equal("bypass", actions.mode_key("bypassPermissions"))
    assert.equal("default", actions.mode_key("somethingNew"))
  end)
end)

describe("skills", function()
  it("tells the analysis of Claire's ticket once the turn ends", function()
    local state = run({
      { hook = "UserPromptSubmit", skill = "ticket-analyze", args = "SPLT-2621" },
      { hook = "Stop", reply = "## Priority\nRecommended High" },
    })
    assert.equal("ticket_analyzed", state.skill_done.moment)
    assert.equal("SPLT-2621", state.skill_done.vars.ticket)
  end)

  it("tells it only once, on the turn that finished it", function()
    local state = run({
      { hook = "UserPromptSubmit", skill = "ticket-analyze" },
      { hook = "Stop" },
      { hook = "UserPromptSubmit" },
      { hook = "Stop" },
    })
    assert.is_nil(state.skill_done)
  end)

  it("tells Inde's implementation on the turn that changed files", function()
    local state = run({
      { hook = "PreToolUse", tool = "Skill", skill = "ticket-implement", args = "SPLT-2621" },
      { hook = "Stop" },
      { hook = "UserPromptSubmit" },
      { hook = "PostToolUse", tool = "Edit", file = "/haligtree/note.lua" },
      { hook = "Stop" },
    })
    assert.equal("ticket_implemented", state.skill_done.moment)
    assert.equal("one file", state.skill_done.vars.files)
  end)

  it("forgets the skill when a new session starts", function()
    local state = run({
      { hook = "UserPromptSubmit", skill = "pr-review" },
      { hook = "SessionStart", source = "startup" },
    })
    assert.is_nil(state.skill)
  end)
end)
