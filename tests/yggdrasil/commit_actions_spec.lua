local actions = require("yggdrasil.commit.actions")

describe("message", function()
  it("leaves out the comment lines git would ignore", function()
    local lines = { "Add Claire's anniversary playlist", "", "# left out: notes.md", "" }
    assert.equal("Add Claire's anniversary playlist", actions.message(lines))
  end)

  it("is empty when Malenia left only comments", function()
    assert.equal("", actions.message({ "# nothing here", "  # still nothing" }))
  end)
end)

describe("last_line", function()
  it("tells Claire what the hook is checking now", function()
    assert.equal("ok      lint", actions.last_line("ok      format\nok      lint\n"))
  end)

  it("is nothing while the hook stays quiet", function()
    assert.is_nil(actions.last_line("\n"))
  end)
end)

describe("vibe_line", function()
  it("colors the tone with the vibe Inde typed", function()
    local line = actions.vibe_line("date night", "message")
    assert.is_truthy(line:find('"date night"', 1, true))
    assert.is_truthy(line:find("tone of the message", 1, true))
  end)

  it("follows the style guide when the vibe was skipped", function()
    assert.is_truthy(actions.vibe_line("", "message"):find("style guide", 1, true))
  end)
end)

describe("prompt", function()
  it("carries the style, branch, log and diff Claire drafts from", function()
    local prompt = actions.prompt({
      style = { "No em dashes." },
      vibe = "",
      branch = "feature/love-notes",
      log = "abc123 Add a note for Inde",
      diff = "+ love note",
    })
    for _, part in ipairs({ "No em dashes.", "feature/love-notes", "abc123", "+ love note" }) do
      assert.is_truthy(prompt:find(part, 1, true), part)
    end
  end)
end)

describe("notes", function()
  it("names the new files before the ones left out", function()
    assert.same({
      "",
      "# New files in this commit:",
      "#   love/letter.txt",
      "",
      "# Left out of this commit:",
      "#   .env",
    }, actions.notes({ "love/letter.txt" }, { ".env" }))
  end)

  it("says nothing without files to name", function()
    assert.same({}, actions.notes({}, {}))
  end)

  it("counts the files past the ones it names", function()
    local new = {}
    for index = 1, actions.MOST_NAMED + 5 do
      new[index] = index .. ".txt"
    end
    local notes = actions.notes(new, {})
    assert.equal("#   and 5 more", notes[#notes])
  end)
end)

describe("renote", function()
  it("writes the comments again and leaves Claire's message alone", function()
    local lines = { "Add the vows", "", "For Inde.", "", "# New files in this commit:", "#   old" }
    assert.same(
      { "Add the vows", "", "For Inde.", "", "# New files in this commit:", "#   vows.txt" },
      actions.renote(lines, { "vows.txt" }, {})
    )
  end)
end)

describe("blocked", function()
  it("names the files in conflict", function()
    local why = actions.blocked({
      detached = false,
      rebasing = false,
      conflicts = { "vows.txt", "ring.txt" },
    })
    assert.is_truthy(assert(why):find("vows.txt, ring.txt", 1, true))
  end)

  it("tells a rebase from a detached HEAD", function()
    local why = assert(actions.blocked({ detached = true, rebasing = true, conflicts = {} }))
    assert.is_truthy(why:find("rebase", 1, true))
    assert.is_nil(why:find("detached", 1, true))
  end)

  it("has nothing to say on a healthy branch", function()
    assert.is_nil(actions.blocked({ detached = false, rebasing = false, conflicts = {} }))
  end)
end)
