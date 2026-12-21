local actions = require("yggdrasil.desktop.actions")

describe("bundle_of", function()
  it("reads the app in front from lsappinfo", function()
    local stdout = '"CFBundleIdentifier"="com.tinyspeck.slackmacgap"\n'
    assert.equals("com.tinyspeck.slackmacgap", actions.bundle_of(stdout))
  end)

  it("gives nil when lsappinfo printed nothing", function()
    assert.is_nil(actions.bundle_of(""))
    assert.is_nil(actions.bundle_of(nil))
  end)
end)

describe("watching", function()
  it("stays quiet while Claire has Ghostty in front", function()
    assert.is_true(actions.watching("com.mitchellh.ghostty"))
  end)

  it("calls her back while she reads Inde's love note in Slack", function()
    assert.is_false(actions.watching("com.tinyspeck.slackmacgap"))
  end)

  it("calls back when macOS did not say which app is in front", function()
    assert.is_false(actions.watching(nil))
  end)
end)

describe("app_for", function()
  it("brings back iTerm when Claude runs there", function()
    assert.equals("com.googlecode.iterm2", actions.app_for("iTerm.app"))
  end)

  it("brings back Ghostty when the terminal is unknown", function()
    assert.equals("com.mitchellh.ghostty", actions.app_for(nil))
  end)
end)

describe("subtitle", function()
  it("says what happened and in which repo", function()
    local subtitle = actions.subtitle("claude_wrapped", "/Users/malenia/haligtree/love-notes")
    assert.equals("Claude finished · love-notes", subtitle)
  end)

  it("says only what happened when the folder is unknown", function()
    assert.equals("Claude needs you", actions.subtitle("claude_waiting", nil))
  end)
end)

describe("group", function()
  it("keeps one note per session", function()
    assert.equals("yggdrasil-claude-anniversary", actions.group("anniversary"))
  end)
end)

describe("command", function()
  local note = {
    title = "Malenia",
    message = "Your playlist for Inde is ready.",
    group = "yggdrasil-claude-anniversary",
    activate = "com.mitchellh.ghostty",
  }

  it("builds a silent terminal-notifier call", function()
    assert.same({
      "terminal-notifier",
      "-title",
      "Malenia",
      "-message",
      "Your playlist for Inde is ready.",
      "-group",
      "yggdrasil-claude-anniversary",
      "-activate",
      "com.mitchellh.ghostty",
    }, actions.command(note))
  end)

  it("adds the subtitle and the portrait when there are some", function()
    local cmd = actions.command(vim.tbl_extend("force", note, {
      subtitle = "Claude finished · love-notes",
      image = "/tmp/malenia.jpg",
    }))
    assert.same(
      { "-subtitle", "Claude finished · love-notes", "-contentImage", "/tmp/malenia.jpg" },
      vim.list_slice(cmd, 10)
    )
  end)

  it("escapes a line that starts with a bracket", function()
    local cmd = actions.command(vim.tbl_extend("force", note, { message = "[sighs] Done." }))
    assert.equals("\\[sighs] Done.", cmd[5])
  end)
end)

describe("diagnosis", function()
  local report = table.concat({
    "terminal-notifier 3.1.0",
    "  authorization       denied",
    "  alerts              disabled",
    "  alert style         banners",
  }, "\n")

  it("reads the authorization and the alerts from the report", function()
    assert.same({ authorization = "denied", alerts = "disabled" }, actions.diagnosis(report))
  end)

  it("reads nothing from an empty answer", function()
    assert.same({}, actions.diagnosis(nil))
  end)
end)

describe("verdict", function()
  it("warns when macOS turned Malenia's notes off", function()
    local level, _, advice = actions.verdict({ authorization = "denied", alerts = "enabled" })
    assert.equal("warn", level)
    assert.truthy((advice or ""):find("System Settings", 1, true))
  end)

  it("warns when Claire may post but her alerts stay hidden", function()
    assert.equal("warn", (actions.verdict({ authorization = "authorized", alerts = "disabled" })))
  end)

  it("says the first note asks when macOS was never asked", function()
    assert.equal("info", (actions.verdict({ authorization = "unknown" })))
  end)

  it("is ok when Inde's anniversary note can show", function()
    assert.equal("ok", (actions.verdict({ authorization = "authorized", alerts = "enabled" })))
  end)
end)

describe("page_for", function()
  it("opens the PR Claude made for Inde's anniversary playlist", function()
    local found = {
      moment = "claude_pr_opened",
      vars = { number = "14", url = "https://example.invalid/pull/14" },
    }
    assert.equal("https://example.invalid/pull/14", actions.page_for(found))
  end)

  it("posts a note for a PR whose address never came", function()
    assert.is_nil(actions.page_for({ moment = "claude_pr_opened", vars = { number = "14" } }))
  end)

  it("never opens a page that is not https", function()
    local found = { moment = "claude_pr_opened", vars = { url = "file:///etc/hosts" } }
    assert.is_nil(actions.page_for(found))
  end)

  it("posts a note when Claire's turn only finished", function()
    assert.is_nil(actions.page_for({ moment = "claude_wrapped" }))
  end)
end)

describe("terminal_note", function()
  it("reads the title and the body of Claude's note to the terminal", function()
    local note =
      actions.terminal_note("\27]777;notify;Claude Code · love-notes;Inde's playlist is ready")
    assert.same({ title = "Claude Code · love-notes", body = "Inde's playlist is ready" }, note)
  end)

  it("keeps every semicolon of the body", function()
    local note = actions.terminal_note("\27]777;notify;Claude Code;Malenia; then Claire; then Inde")
    assert.equal("Malenia; then Claire; then Inde", (note or {}).body)
  end)

  it("drops the terminator when the terminal leaves it on", function()
    local note = actions.terminal_note("\27]777;notify;Claude Code;Done\27\\")
    assert.equal("Done", (note or {}).body)
  end)

  it("ignores the progress bar and the window title", function()
    assert.is_nil(actions.terminal_note("\27]9;4;3;"))
    assert.is_nil(actions.terminal_note("\27]0;✳ Anniversary dinner"))
  end)
end)

describe("claude_moment", function()
  it("calls a finished turn when Claude waits for Claire's input", function()
    local note = { title = "Claude Code · dates", body = "Claude is waiting for your input" }
    assert.same({ moment = "claude_wrapped" }, actions.claude_moment(note))
  end)

  it("calls a permission waiting when Claude asks Malenia for one", function()
    local note = { title = "Claude Code", body = "Claude needs your permission to use Bash" }
    assert.same({ moment = "claude_waiting" }, actions.claude_moment(note))
  end)

  it("leaves another program's note alone", function()
    assert.is_nil(actions.claude_moment({ title = "Wesker's build", body = "done" }))
    assert.is_nil(actions.claude_moment(nil))
  end)
end)

describe("hooks_alive", function()
  it("trusts the hooks that reached the editor a minute ago", function()
    assert.is_true(actions.hooks_alive(1000, 1060))
  end)

  it("takes over when the hooks went quiet long ago or never came", function()
    assert.is_false(actions.hooks_alive(1000, 1000 + actions.HOOK_FRESH_S))
    assert.is_false(actions.hooks_alive(nil, 1000))
  end)
end)

describe("desktop fallback isolation", function()
  it("does not suppress Malenia's terminal for Claire's project", function()
    local receipts = { ["/terrasave/letters"] = { claude_wrapped = 1000 } }
    assert.is_false(actions.received(receipts, "/haligtree/playlist", "claude_wrapped", 1010))
    assert.is_true(actions.received(receipts, "/terrasave/letters", "claude_wrapped", 1010))
    assert.is_false(actions.received(receipts, "/terrasave/letters", "claude_waiting", 1010))
    assert.is_false(actions.received(receipts, "/terrasave/letters", "claude_wrapped", 1090))
  end)
  it("does not trust timestamps from a clock that moved backwards", function()
    assert.is_false(actions.hooks_alive(1000, 900))
  end)
  it("uses the terminal's project after the editor traveled elsewhere", function()
    assert.equal(
      "/haligtree/playlist",
      actions.terminal_cwd("term:///haligtree/playlist//123:/bin/zsh")
    )
    assert.is_nil(actions.terminal_cwd("/terrasave/notes.md"))
  end)
  it("rejects unrelated titles and malformed terminal data", function()
    assert.is_nil(actions.claude_moment({ title = "Claude Codebook", body = "Done" }))
    assert.is_nil(actions.terminal_note({ sequence = true }))
  end)
end)
