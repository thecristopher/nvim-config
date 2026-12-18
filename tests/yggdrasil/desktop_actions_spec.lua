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
