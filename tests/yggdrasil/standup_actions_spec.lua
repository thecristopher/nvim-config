local actions = require("yggdrasil.standup.actions")

local function at(day)
  return os.time({ year = 2026, month = 12, day = day, hour = 10 })
end

describe("since", function()
  it("looks back to Friday on Monday, the morning after Claire's weekend with Inde", function()
    assert.equal("2026-12-11", actions.since(at(14)))
  end)

  it("looks back one day on Tuesday through Friday", function()
    assert.equal("2026-12-14", actions.since(at(15)))
    assert.equal("2026-12-17", actions.since(at(18)))
  end)

  it("looks back to Friday on Saturday and Sunday", function()
    assert.equal("2026-12-18", actions.since(at(19)))
    assert.equal("2026-12-18", actions.since(at(20)))
  end)
end)

describe("parse_log", function()
  it("reads Malenia's commits and skips lines that are not one", function()
    local commits = actions.parse_log({
      "a1b2c3\t2026-12-17T21:04:00-06:00\tAdd a love note for Inde's anniversary",
      "not a commit",
    })
    assert.equal(1, #commits)
    assert.equal("a1b2c3", commits[1].sha)
    assert.equal("Add a love note for Inde's anniversary", commits[1].subject)
  end)
end)

describe("parse_prs", function()
  it("gives nothing when gh did not answer JSON", function()
    assert.is_nil(actions.parse_prs("gh: not logged in"))
  end)
end)

describe("day_before", function()
  it("crosses the month and the year", function()
    assert.equal("2026-12-16", actions.day_before("2026-12-17"))
    assert.equal("2025-12-31", actions.day_before("2026-01-01"))
  end)
end)

describe("by_repo", function()
  it("keeps Claire's and Inde's clones apart when their folders share a name", function()
    local found = actions.by_repo({
      { dir = "/claire/vows", commits = { { sha = "a", subject = "Roses" } } },
      { dir = "/inde/vows", commits = { { sha = "b", subject = "Gold" } } },
      { dir = "/inde/letters", commits = {} },
    })
    assert.equal("Roses", found["claire/vows"][1].subject)
    assert.equal("Gold", found["inde/vows"][1].subject)
    assert.same({}, found.letters)
  end)

  it("counts a commit two clones share once", function()
    local same = { { sha = "a", subject = "Roses" } }
    local found = actions.by_repo({
      { dir = "/claire/vows", commits = same },
      { dir = "/inde/vows", commits = same },
    })
    assert.equal(1, actions.commit_count(found))
  end)
end)

describe("a date in UTC", function()
  local zone
  before_each(function()
    zone = vim.env.TZ
    vim.env.TZ = "America/Mexico_City"
    -- strftime and mktime read a new zone only once somebody asks for it
    vim.fn.strftime("%Z")
  end)
  after_each(function()
    vim.env.TZ = zone
    vim.fn.strftime("%Z")
  end)

  it("belongs to the evening Malenia lived it", function()
    local pr = { url = "u", createdAt = "2026-12-17T03:00:00Z", updatedAt = "2026-12-17T03:00:00Z" }
    assert.equal("updated", actions.pr_deed(pr, "2026-12-17", {}))
    assert.equal("opened", actions.pr_deed(pr, "2026-12-16", {}))
    assert.same({}, actions.touched({ pr }, "2026-12-17"))
    assert.same({ pr }, actions.touched({ pr }, "2026-12-16"))
  end)
end)

describe("pr_deed", function()
  local since = "2026-12-17"

  it("says merged when gh listed the PR as merged", function()
    local pr = { url = "u1", createdAt = "2026-12-01T00:00:00Z", state = "closed" }
    assert.equal("merged", actions.pr_deed(pr, since, { u1 = true }))
  end)

  it("says opened for a PR created since the last workday", function()
    local pr = { url = "u2", createdAt = "2026-12-17T09:00:00Z", state = "open" }
    assert.equal("opened", actions.pr_deed(pr, since, {}))
  end)

  it("says closed for an older PR closed without merging", function()
    local pr =
      { url = "u3", createdAt = "2026-12-01", state = "closed", closedAt = "2026-12-17T12:00:00Z" }
    assert.equal("closed", actions.pr_deed(pr, since, {}))
  end)

  it("says updated for an older PR still open", function()
    local pr = { url = "u4", createdAt = "2026-12-01", state = "open" }
    assert.equal("updated", actions.pr_deed(pr, since, {}))
  end)
end)

describe("pr_lines", function()
  it("leads with what shipped", function()
    local prs = {
      {
        url = "u1",
        number = 7,
        title = "Shared playlist",
        createdAt = "2026-12-01",
        state = "open",
        repository = { name = "terrasave" },
      },
      {
        url = "u2",
        number = 9,
        title = "Date night calendar",
        createdAt = "2026-12-01",
        state = "closed",
        repository = { name = "haligtree" },
      },
    }
    assert.same({
      "- Merged haligtree#9 Date night calendar",
      "- Worked on terrasave#7 Shared playlist",
    }, actions.pr_lines(prs, "2026-12-17", { u2 = true }))
  end)

  it("marks a draft", function()
    local prs = {
      {
        url = "u1",
        number = 3,
        title = "Love letters",
        createdAt = "2026-12-17",
        isDraft = true,
        repository = { name = "haligtree" },
      },
    }
    assert.same(
      { "- Opened haligtree#3 Love letters (draft)" },
      actions.pr_lines(prs, "2026-12-17", {})
    )
  end)
end)

describe("commit_lines", function()
  it("puts the busiest repo first and leaves out the quiet ones", function()
    local lines = actions.commit_lines({
      terrasave = { { subject = "Fix Claire's anniversary reminder" } },
      haligtree = { { subject = "Add Malenia's playlist" }, { subject = "Fix the playlist order" } },
      raccoon = {},
    })
    assert.same({
      "- haligtree (2)",
      "  - Add Malenia's playlist",
      "  - Fix the playlist order",
      "- terrasave (1)",
      "  - Fix Claire's anniversary reminder",
    }, lines)
  end)
end)

describe("commit_count", function()
  it("counts every commit across repos", function()
    assert.equal(3, actions.commit_count({ a = { {}, {} }, b = { {} } }))
  end)
end)

describe("draft", function()
  it("never takes a silent GitHub for a day without PRs", function()
    local text = table.concat(
      actions.draft({ since = "2026-12-17", by_repo = {}, prs = {}, merged = {}, unread = true }),
      "\n"
    )
    assert.is_truthy(text:find("GitHub did not answer", 1, true))
    assert.is_nil(text:find("Nothing committed or opened", 1, true))
  end)

  it("says nothing was done on a quiet day and still leaves room for today", function()
    local lines = actions.draft({ since = "2026-12-17", by_repo = {}, prs = {}, merged = {} })
    assert.same({
      "Since 2026-12-17",
      "",
      "- Nothing committed or opened",
      "",
      "Today",
      "- ",
      "",
      "Blockers",
      "- None",
    }, lines)
  end)
end)
