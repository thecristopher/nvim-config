local actions = require("yggdrasil.pr.actions")

describe("parse_draft", function()
  it("splits Claude's TITLE and === answer for Malenia's PR", function()
    local title, body = actions.parse_draft(
      "TITLE: [feature/haligtree] Add the love letter\n===\nA note for Miquella.\n\n## What changed\n- Wrote it"
    )
    assert.equal("[feature/haligtree] Add the love letter", title)
    assert.equal("A note for Miquella.\n\n## What changed\n- Wrote it", body)
  end)

  it("falls back to the first line when the format slipped", function()
    local title, body = actions.parse_draft("Plan Claire's date\nDinner at eight")
    assert.equal("Plan Claire's date", title)
    assert.equal("Dinner at eight", body)
  end)
end)

describe("read_draft", function()
  it("reads the title and the body after the blank line", function()
    local title, body = actions.read_draft({ " Share Inde's playlist ", "", "Every song", "" })
    assert.equal("Share Inde's playlist", title)
    assert.equal("Every song", body)
  end)
end)

describe("push_plan", function()
  it("pushes a new branch with its upstream first", function()
    local cmd, question = actions.push_plan("feature/date-night", false, 0)
    assert.same({
      "git",
      "push",
      "-u",
      "origin",
      "refs/heads/feature/date-night:refs/heads/feature/date-night",
    }, cmd)
    assert.is_truthy(assert(question):find("no upstream", 1, true))
  end)

  it("asks nothing when every commit is already on GitHub", function()
    assert.is_nil(actions.push_plan("feature/date-night", true, 0))
  end)

  it("pushes the commits Claire has not pushed yet", function()
    local cmd, question = actions.push_plan("feature/date-night", true, 3)
    assert.same(
      { "git", "push", "origin", "refs/heads/feature/date-night:refs/heads/feature/date-night" },
      cmd
    )
    assert.is_truthy(assert(question):find("3 unpushed", 1, true))
  end)
end)

describe("gh_command", function()
  it("creates a PR from the branch into its base", function()
    local cmd = actions.gh_command({ base = "main", branch = "feature/rings" }, "Rings", "/tmp/b")
    assert.same({
      "gh",
      "pr",
      "create",
      "--title",
      "Rings",
      "--body-file",
      "/tmp/b",
      "--base",
      "main",
      "--head",
      "feature/rings",
    }, cmd)
  end)

  it("edits the PR Malenia already opened", function()
    local cmd = actions.gh_command(
      { base = "main", branch = "feature/rings", pr = { number = 42 } },
      "Rings",
      "/tmp/b"
    )
    assert.same({ "gh", "pr", "edit", "42", "--title", "Rings", "--body-file", "/tmp/b" }, cmd)
  end)
end)

describe("prompt", function()
  it("asks for the branch in brackets in the title", function()
    local prompt = actions.prompt({
      branch = "feature/rings",
      base = "main",
      style = {},
      vibe = "",
      log = "",
      diff = "",
    })
    assert.is_truthy(prompt:find("TITLE: [feature/rings]", 1, true))
  end)
end)

describe("parse_draft with a deed", function()
  local answer = table.concat({
    "TITLE: [bugfix/date-night] Fix the reservation time for Claire and Inde",
    "KIND: fix",
    "DEED: the dinner booked on the wrong night.",
    "===",
    "Dinner lands on the right night now.",
  }, "\n")

  it("keeps the title and the body as they were", function()
    local title, body = actions.parse_draft(answer)
    assert.equal("[bugfix/date-night] Fix the reservation time for Claire and Inde", title)
    assert.equal("Dinner lands on the right night now.", body)
  end)

  it("reads what the work solved, without the trailing period", function()
    local _, _, deed = actions.parse_draft(answer)
    assert.same({ kind = "fix", deed = "the dinner booked on the wrong night" }, deed)
  end)

  it("reads no deed from Malenia's older answer without one", function()
    local _, _, deed = actions.parse_draft("TITLE: [feature/haligtree] Add the letter\n===\nBody")
    assert.same({}, deed)
  end)
end)

describe("prompt with a deed", function()
  it("asks what the work solved and what kind it is", function()
    local prompt = actions.prompt({
      branch = "feature/rings",
      base = "main",
      style = {},
      vibe = "",
      log = "",
      diff = "",
    })
    assert.is_truthy(prompt:find("KIND:", 1, true))
    assert.is_truthy(prompt:find("DEED:", 1, true))
  end)
end)

describe("pr_url", function()
  it("finds the address of Claire's new PR", function()
    local out = "https://github.com/terrasave/love-notes/pull/14"
    assert.equal(out, actions.pr_url(out))
  end)

  it("skips the warning gh prints before the address", function()
    local out = "Warning: 2 uncommitted changes\nhttps://github.com/haligtree/dates/pull/7"
    assert.equal("https://github.com/haligtree/dates/pull/7", actions.pr_url(out))
  end)

  it("finds nothing when gh printed no PR for Inde", function()
    assert.is_nil(actions.pr_url("a pull request already exists"))
    assert.is_nil(actions.pr_url(nil))
  end)
end)

describe("Aelith after the full moon", function()
  local victory = require("yggdrasil.pr.victory")
  local page = "https://github.com/thecristopher/nvim-config/pull/132"
  local region = { pr_victories = { Rennala = "[proud] PR {number} is open." } }

  it("names the confirmed PR and keeps other fights unchanged", function()
    assert.equals("[proud] PR 132 is open.", victory.line(region, "Rennala", page))
    assert.is_nil(victory.line(region, "Margit", page))
    assert.is_nil(victory.line(region, "Rennala", ""))
    assert.is_nil(victory.line({}, "Rennala", page))
  end)

  it("keeps the earned scene behind the PR line when the browser takes focus", function()
    local motion = require("yggdrasil.motion")
    local previous, steps = motion.focused, {}
    local opts = assert(victory.after("PR 132 is open.", function()
      steps[#steps + 1] = "browser"
    end))
    opts.after_dialogue(function()
      steps[#steps + 1] = "scene"
    end)
    assert.same({}, steps)
    rawset(motion, "focused", function()
      return false
    end)
    opts.on_over()
    opts.on_over()
    vim.wait(600, function()
      return false
    end)
    rawset(motion, "focused", previous)
    assert.same({ "browser" }, steps)
    vim.api.nvim_exec_autocmds("FocusGained", {})
    vim.api.nvim_exec_autocmds("FocusGained", {})
    assert.same({ "browser", "scene" }, steps)
  end)

  it("hands the browser the page only once", function()
    local count = 0
    local opts = assert(victory.after("The moon is down.", function()
      count = count + 1
    end))
    assert.equals(0, count)
    opts.on_over()
    opts.on_over()
    assert.equals(1, count)
  end)
end)
