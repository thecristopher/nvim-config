local actions = require("yggdrasil.queue.actions")
local feeds = require("yggdrasil.queue.actions.feeds")
local today = require("yggdrasil.hud.actions.today")

local NOW = assert(actions.epoch("2026-12-21T12:00:00Z"))
local CLOCK = { now = NOW, today = "2026-12-21" }
local INDE = "inde-1"

local function issue(key, fields)
  return vim.tbl_extend("force", {
    key = key,
    project = key:match("^(%w+)"),
    summary = "Playlist for " .. key,
    status = "To-Do",
    category = "new",
    priority = "P2 - Medium ",
    updated = "2026-12-20T09:00:00.000-0500",
  }, fields or {})
end

local function labels(rows)
  return vim.tbl_map(function(row)
    return row.label
  end, rows)
end

describe("queue dates and priorities", function()
  it("reads the same instant whatever offset it was written with", function()
    assert.equal(0, actions.epoch("1970-01-01T00:00:00Z"))
    assert.equal(1709208000, actions.epoch("2024-02-29T12:00:00.000+0000"))
    assert.equal(
      actions.epoch("2026-12-21T17:00:00Z"),
      actions.epoch("2026-12-21T12:00:00.000-0500")
    )
    assert.is_nil(actions.epoch("Malenia's birthday"))
  end)

  it("ranks both ways Jira names a priority", function()
    assert.equal(1, actions.priority("P1 - High "))
    assert.equal(1, actions.priority("High"))
    assert.is_true(actions.priority(nil) > actions.priority("P4 - Lowest"))
  end)
end)

describe("the queue's order", function()
  it("puts who waits on Inde first, then dates, work, decisions and the backlog", function()
    local rows = actions.build({
      issues = {
        issue("HAL-1"),
        issue("HAL-2", { category = "indeterminate", status = "In Progress" }),
        issue("HAL-3", { due = "2026-12-21" }),
      },
      board = { issue("HAL-4"), issue("HAL-6") },
      ready = { ["HAL-4"] = true },
      mentions = {
        {
          key = "HAL-5",
          summary = "Vows",
          author = "Claire",
          ask = "Which song?",
          at = NOW,
        },
      },
    }, CLOCK)
    assert.same({ "HAL-5", "HAL-3", "HAL-2", "HAL-4", "HAL-1" }, labels(rows))
  end)

  it("joins everything about one ticket in one row led by the strongest reason", function()
    local rows = actions.build({
      issues = { issue("HAL-1", { category = "indeterminate", status = "Code Review" }) },
      pulls = {
        {
          number = 7,
          title = "Anniversary",
          branch = "feature/HAL-1-letter",
          repo = "haligtree/letters",
          url = "https://github.com/haligtree/letters/pull/7",
          ci = "failed",
          updated = "2026-12-20T09:00:00Z",
        },
      },
    }, CLOCK)
    assert.equal(1, #rows)
    assert.equal("ci", rows[1].move.kind)
    assert.same({ "CI failed on #7", "Code Review" }, rows[1].why)
    assert.equal("Playlist for HAL-1", rows[1].summary)
  end)

  it("sends work nobody touched in a month and blocked tickets to the backlog", function()
    local rows = actions.build({
      issues = {
        issue("HAL-1", { status = "Blocked" }),
        issue("HAL-2", {
          category = "indeterminate",
          status = "In Progress",
          updated = "2026-10-01T00:00:00Z",
        }),
      },
    }, CLOCK)
    assert.equal(actions.NEXT, rows[1].lane)
    assert.equal("HAL-2", rows[1].label)
    assert.equal("In Progress, untouched for 81 days", rows[1].why[1])
    assert.equal(actions.NEXT, rows[2].lane)
  end)

  it("keeps a review of a PR without a ticket under its repo and number", function()
    local url = "https://github.com/terrasave/vows/pull/9"
    local rows = actions.build({
      reviews = {
        { number = 9, title = "Love note", repo = "terrasave/vows", url = url, author = "claire" },
      },
    }, CLOCK)
    assert.equal("vows#9", rows[1].label)
    assert.same({ kind = "review", url = url }, rows[1].move)
    assert.is_nil(rows[1].key)
  end)

  it("lets a person go before a robot", function()
    local rows = actions.build({
      reviews = {
        { number = 1, title = "Docs", repo = "a/b", url = "u", author = "docs[bot]" },
      },
      mentions = {
        { key = "HAL-1", summary = "", author = "svc-bell", bot = true, ask = "?", at = NOW },
        { key = "HAL-2", summary = "", author = "Claire R", ask = "Roses?", at = NOW },
      },
    }, CLOCK)
    assert.same({ "HAL-2", "b#1", "HAL-1" }, labels(rows))
    assert.equal("Claire asked: Roses?", rows[1].why[1])
  end)

  it("offers the step of every reason, each once", function()
    local url = "https://github.com/haligtree/letters/pull/7"
    local rows = actions.build({
      issues = { issue("HAL-1") },
      mentions = {
        { key = "HAL-1", author = "Claire", ask = "Review it?", review = url, at = NOW },
      },
      reviews = {
        {
          number = 7,
          title = "HAL-1 vows",
          repo = "haligtree/letters",
          url = url,
          author = "claire",
        },
      },
    }, CLOCK)
    local kinds = vim.tbl_map(function(move)
      return move.kind
    end, rows[1].moves)
    assert.same({ "review", "analyze" }, kinds)
    assert.equal("Review it?", rows[1].mention.ask)
  end)

  it("keeps the team's unowned tickets in a list of their own", function()
    local board = { issue("HAL-1", { priority = "P3 - Low" }), issue("HAL-2"), issue("HAL-3") }
    local ready = { ["HAL-3"] = true }
    assert.same({ "HAL-3" }, labels(actions.build({ board = board, ready = ready }, CLOCK)))
    assert.same({ "HAL-2", "HAL-1" }, labels(actions.unowned(board, ready)))
  end)

  it("says who holds a ticket and leaves the blocked ones last", function()
    local board = {
      issue("HAL-1", { priority = "P1 - High", status = "Blocked" }),
      issue("HAL-2", { holder = "Claire" }),
    }
    local rows = actions.unowned(board, {})
    assert.same({ "HAL-2", "HAL-1" }, labels(rows))
    assert.equal("Claire holds it in the backlog", rows[1].why[1])
    assert.equal("Blocked, Nobody has it yet", rows[2].why[1])
  end)

  it("asks for approval once the desk analyzed a ticket", function()
    local rows = actions.build({
      issues = { issue("HAL-1"), issue("HAL-2") },
      ready = { ["HAL-1"] = true },
    }, CLOCK)
    assert.equal("HAL-1", rows[1].label)
    assert.equal("approve", rows[1].move.kind)
    assert.equal("analyze", rows[2].move.kind)
  end)

  it("leaves abandoned PRs out and counts the backlog it hides", function()
    local issues = {}
    for i = 1, actions.NEXT_LIMIT + 3 do
      issues[i] = issue("HAL-" .. i)
    end
    local rows, hidden = actions.build({
      issues = issues,
      pulls = {
        {
          number = 1,
          title = "Old vows",
          branch = "old",
          repo = "a/b",
          url = "u",
          review = "APPROVED",
          updated = "2026-02-20T00:00:00Z",
        },
      },
    }, CLOCK)
    assert.equal(actions.NEXT_LIMIT, #rows)
    assert.equal(3, hidden)
  end)
end)

describe("a backlog full of copies", function()
  local function copies(count)
    local issues = {}
    for i = 1, count do
      local summary = ("[letter-%d] Fix the seal"):format(i)
      issues[i] = issue("HAL-" .. i, { summary = summary, priority = "P1 - High" })
    end
    return issues
  end

  it("shows the same work once and leaves room for Inde's other tickets", function()
    local issues = copies(20)
    table.insert(issues, issue("HAL-90"))
    local rows, hidden = actions.build({ issues = issues }, CLOCK)
    assert.same({ "20 alike", "HAL-90" }, labels(rows))
    assert.equal(20, #rows[1].copies)
    assert.equal(0, hidden)
  end)

  it("keeps two alike apart, and one in progress on its own row", function()
    assert.equal(2, #actions.build({ issues = copies(2) }, CLOCK))
    local issues = copies(4)
    issues[1].category, issues[1].status = "indeterminate", "In Progress"
    assert.same({ "HAL-1", "3 alike" }, labels(actions.build({ issues = issues }, CLOCK)))
  end)
end)

describe("a ticket Inde already answered on", function()
  it("stays up until it is planned", function()
    local issues = { issue("HAL-1", { priority = "P1 - High" }), issue("HAL-2") }
    local rows = actions.build({ issues = issues, answered = { "HAL-2" } }, CLOCK)
    assert.equal("HAL-2", rows[1].label)
    assert.equal("You answered, now plan it", rows[1].why[1])
    issues[2].category, issues[2].status = "indeterminate", "Code Review"
    rows = actions.build({ issues = issues, answered = { "HAL-2" } }, CLOCK)
    assert.is_false(vim.tbl_contains(rows[1].why, "You answered, now plan it"))
  end)
end)

describe("a ticket found by hand", function()
  local moves = require("yggdrasil.queue.moves")
  local search = require("yggdrasil.queue.actions.search")

  local function shorts(found)
    return vim.tbl_map(function(step)
      return step.short or step.name
    end, moves.steps(actions.single(found, {})))
  end

  it("asks who takes one of Inde's", function()
    local browser = "Open the ticket in the browser"
    local mine = issue("HAL-1", { mine = true })
    assert.same({ "for me", "delegate", "only read", browser }, shorts(mine))
  end)

  it("never takes Claire's ticket with a plain Enter", function()
    local claire = issue("HAL-1", { owner = "Claire" })
    assert.equal("only read", shorts(claire)[1])
    assert.is_truthy(actions.single(claire, {}).why[1]:find("With Claire", 1, true))
    claire.category, claire.status = "indeterminate", "In Progress"
    assert.is_false(vim.tbl_contains(shorts(claire), "build"))
    assert.is_true(vim.tbl_contains(shorts(claire), "for me"))
  end)

  it("only reads a closed one", function()
    local steps = shorts(issue("HAL-1", { category = "done", status = "Done" }))
    assert.is_true(vim.tbl_contains(steps, "only read"))
    assert.is_false(vim.tbl_contains(steps, "for me"))
  end)

  it("asks Jira by key or by words, never with what could change the query", function()
    assert.equal('key = "HAL-12"', search.query(" hal-12 ").jql)
    local jql = search.query('vows" OR project = "umbrella').jql
    assert.equal('text ~ "vows* OR* project* umbrella*" ORDER BY updated DESC', jql)
    assert.is_nil(search.query("ab"))
  end)

  it("tells whose each one is", function()
    local function found(assignee)
      local raw = { key = "HAL-1", fields = { summary = "Vows", assignee = assignee } }
      return search.whose(assert(search.found(raw, INDE, { ["claire-1"] = "Claire" })))
    end
    assert.equal("yours", found({ accountId = INDE, displayName = "Inde" }))
    assert.equal("Claire", found({ accountId = "claire-1", displayName = "claire.r" }))
    assert.equal("Malenia", found({ accountId = "malenia-1", displayName = "Malenia" }))
    assert.equal("nobody", found(vim.NIL))
  end)

  it("puts what is already here first and each ticket once", function()
    local here = { issue("HAL-1", { mine = true }), issue("HAL-2") }
    local listed = search.merge("hal-1", here, { issue("HAL-1"), issue("HAL-12") })
    assert.equal(2, #listed)
    assert.is_true(listed[1].mine)
    assert.equal("HAL-12", listed[2].key)
  end)
end)

describe("mentions", function()
  local function comment(id, author, created, words)
    local content = {}
    local people = { ["@inde"] = INDE, ["@leon"] = "leon" }
    for _, word in ipairs(words) do
      local person = people[word]
      table.insert(
        content,
        person and { type = "mention", attrs = { id = person, text = word } }
          or { type = "text", text = word .. " " }
      )
    end
    return {
      id = id,
      created = created,
      author = { accountId = author, displayName = author },
      body = { type = "doc", content = { { type = "paragraph", content = content } } },
    }
  end

  local function read(comments, assignee)
    local fields = { summary = "Vows", comment = { comments = comments } }
    fields.assignee = assignee and { accountId = assignee } or nil
    local raw = { key = "HAL-1", fields = fields }
    return feeds.mention(raw, INDE, NOW - 7 * 86400)
  end

  it("finds what Claire asked Inde", function()
    local found = assert(read({
      comment("1", "claire", "2026-12-20T09:00:00Z", { "@inde", "which song do we dance to?" }),
    }))
    assert.equal("which song do we dance to?", found.ask)
    assert.equal("claire", found.author)
    assert.is_false(found.bot)
  end)

  it("drops a comment that only names Inde", function()
    local at = "2026-12-20T09:00:00Z"
    for _, words in ipairs({
      { "@inde", "I'll take this one." },
      { "Merged and shipped.", "@inde" },
      { "@inde", "just FYI, I start tomorrow. Let me know if you have doubts." },
      { "@leon", "could you bring the roses? Thanks cc", "@inde" },
      { "@leon", "which song? ", "@inde", "is right about the vows." },
      { "Is that ok with you", "@leon", "? ", "@inde" },
    }) do
      assert.is_nil(read({ comment("1", "claire", at, words) }), table.concat(words, " "))
    end
  end)

  it("hears every way of asking Inde for something", function()
    local at = "2026-12-20T09:00:00Z"
    for _, words in ipairs({
      { "@inde", "please bring the roses" },
      { "@leon", "@inde", "can we move the date" },
      { "Who picks the song? ", "@leon", "@inde", "?" },
      { "@leon", "the cake is yours. ", "@inde", "need your vows today" },
    }) do
      assert.is_table(read({ comment("1", "claire", at, words) }), table.concat(words, " "))
    end
  end)

  it("keeps a question when a plain mention follows it", function()
    local asked = comment("1", "claire", "2026-12-19T09:00:00Z", { "@inde", "roses?" })
    local told = comment("2", "leon", "2026-12-20T09:00:00Z", { "@inde", "the cake is ready." })
    assert.equal("1", assert(read({ asked, told })).comment)
  end)

  it("keeps the PR Malenia wants reviewed", function()
    local url = "https://github.com/haligtree/letters/pull/7"
    local words = { "@inde", "ready for your review: " .. url .. " thanks" }
    assert.equal(
      url,
      assert(read({ comment("1", "malenia", "2026-12-20T09:00:00Z", words) })).review
    )
  end)

  it("drops it once Inde answered, and brings back a later question", function()
    local asked = comment("1", "claire", "2026-12-19T09:00:00Z", { "@inde", "roses?" })
    local answered = comment("2", INDE, "2026-12-19T10:00:00Z", { "Always" })
    assert.is_nil(read({ asked, answered }))
    local again = comment("3", "malenia", "2026-12-20T09:00:00Z", { "@inde", "and gold?" })
    assert.equal("3", assert(read({ asked, answered, again })).comment)
  end)

  it("remembers for three days that Inde answered on her own ticket", function()
    local function fields(created)
      return {
        key = "HAL-1",
        fields = {
          assignee = { accountId = INDE },
          comment = {
            comments = {
              comment("1", "claire", "2026-12-15T09:00:00Z", { "@inde", "can you check?" }),
              comment("2", INDE, created, { "On it" }),
            },
          },
        },
      }
    end
    assert.is_true(feeds.answered(fields("2026-12-20T09:00:00Z"), INDE, NOW))
    assert.is_false(feeds.answered(fields("2026-12-16T09:00:00Z"), INDE, NOW))
    local claire = fields("2026-12-20T09:00:00Z")
    claire.fields.assignee.accountId = "claire"
    assert.is_false(feeds.answered(claire, INDE, NOW))
  end)

  it("ignores a copy and a mention older than the window", function()
    assert.is_nil(read({
      comment("1", "leon", "2026-12-20T09:00:00Z", { "Deployed. CC:", "@inde" }),
    }))
    assert.is_nil(read({ comment("1", "leon", "2026-11-01T09:00:00Z", { "@inde", "hey" }) }))
  end)

  it("minds the reminder robot only on Inde's own tickets", function()
    local reminder =
      { comment("1", "svc-roundtable", "2026-12-20T09:00:00Z", { "@inde", "progress?" }) }
    assert.is_nil(read(reminder))
    assert.is_nil(read(reminder, "leon"))
    assert.is_true(assert(read(reminder, INDE)).bot)
  end)
end)

describe("a mention that needs no answer", function()
  local NOTE = { key = "HAL-9", comment = "741", ask = "Please keep my letter safe" }

  it("leaves once Inde dismisses it, and a later question from Claire comes back", function()
    local dismissed = { ["741"] = NOW }
    local later = { key = "HAL-9", comment = "742", ask = "Dinner on Friday?" }
    assert.same({}, feeds.waiting({ NOTE }, dismissed))
    assert.same({ later }, feeds.waiting({ later }, dismissed))
  end)

  it("offers the step only on a row with a mention", function()
    local moves = require("yggdrasil.queue.moves")
    local function names(row)
      return vim.tbl_map(function(step)
        return step.name
      end, moves.steps(row))
    end
    local move = { kind = "reply", key = "HAL-9", comment = "741" }
    local step = "Nothing to answer, take it off the queue"
    local asked = { id = "HAL-9", key = "HAL-9", label = "HAL-9", moves = { move }, mention = NOTE }
    local plain = { id = "HAL-8", key = "HAL-8", label = "HAL-8", moves = {} }
    assert.equal(step, names(asked)[2])
    assert.is_false(vim.tbl_contains(names(plain), step))
  end)
end)

describe("the team's backlog", function()
  local CLAIRE = { ["712020:claire-1"] = "Claire" }

  it("asks for what Claire holds besides what nobody has", function()
    local alone = feeds.board_query("team = vows", {}).jql
    local held = feeds.board_query("team = vows", CLAIRE).jql
    assert.is_truthy(alone:find("AND assignee IS EMPTY ORDER", 1, true))
    assert.is_truthy(held:find('(assignee IS EMPTY OR assignee IN ("712020:claire-1"))', 1, true))
  end)

  it("goes on from the last page and knows which one is the last", function()
    assert.equal("t2", feeds.board_query("team = vows", {}, "t2").nextPageToken)
    assert.equal("t2", feeds.next_page({ nextPageToken = "t2" }))
    assert.is_nil(feeds.next_page({ nextPageToken = "t2", isLast = true }))
    assert.is_nil(feeds.next_page({ nextPageToken = vim.NIL }))
  end)

  it("names the holder only on tickets that have one", function()
    local function raw(key, assignee)
      return { key = key, fields = { summary = "Vows", assignee = assignee } }
    end
    local found = feeds.board({
      raw("HAL-1", { accountId = "712020:claire-1" }),
      raw("HAL-2", vim.NIL),
      { key = "Wesker's note" },
    }, CLAIRE)
    assert.equal(2, #found)
    assert.equal("Claire", found[1].holder)
    assert.is_nil(found[2].holder)
  end)
end)

describe("feeds", function()
  it("reads open PRs, the ones without checks included", function()
    local pulls = assert(feeds.pulls(vim.json.encode({
      data = {
        viewer = {
          pullRequests = {
            nodes = {
              {
                number = 7,
                title = "Letter",
                url = "u",
                isDraft = false,
                headRefName = "HAL-1",
                reviewDecision = vim.NIL,
                updatedAt = "2026-12-20T09:00:00Z",
                repository = { nameWithOwner = "haligtree/letters" },
                commits = { nodes = { { commit = { statusCheckRollup = vim.NIL } } } },
              },
            },
          },
        },
      },
    })))
    assert.equal("haligtree/letters", pulls[1].repo)
    assert.is_nil(pulls[1].ci)
    assert.is_nil(pulls[1].review)
    assert.is_nil(feeds.pulls("Wesker cut the line"))
  end)

  it("only counts fresh analyses still waiting", function()
    assert.same(
      { ["HAL-1"] = true },
      feeds.ready({
        { key = "HAL-1", status = "ready", stale = false },
        { key = "HAL-2", status = "ready", stale = true },
        { key = "HAL-3", status = "approved" },
      })
    )
    assert.same({}, feeds.ready(nil))
  end)
end)

describe("the HUD around the queue", function()
  it("keeps the work and moves the company to the memories", function()
    local work, company = today.split({
      { name = "HAL-1" },
      { name = "Margit", source = "yggdrasil.ladder" },
      { name = "A song", source = "yggdrasil.music" },
      { name = "Standup", source = "yggdrasil.standup" },
    })
    assert.equal(2, #work)
    assert.equal("Margit", company[1].name)
    assert.equal(1, #company)
  end)

  it("follows the selected row when a new one lands above it", function()
    local items = { { id = "HAL-9" }, { id = "HAL-1" } }
    assert.equal(2, today.place_of(items, "HAL-1", 1))
    assert.equal(1, today.place_of(items, "gone", 1))
  end)
end)

describe("the keys under a brief", function()
  local brief = require("yggdrasil.queue.actions.brief")
  local moves = require("yggdrasil.queue.moves")

  local function footer(move, assigned)
    local row = { id = "HAL-9", key = "HAL-9", moves = { move }, assigned = assigned }
    return brief.footer(moves.steps(row))
  end

  it("tells Inde she can delegate a ticket, not only keep it", function()
    assert.equal(
      "Enter for me · 2 delegate · 3 only read · 4 more · j k scroll · q back",
      footer({ kind = "analyze", key = "HAL-9", status = "To-Do" })
    )
  end)

  it("fits the build of a refined ticket in the brief", function()
    local text = footer({ kind = "analyze", key = "HAL-9", status = "Refined" }, true)
    assert.is_truthy(text:find("3 build · 4 only read · 5 more", 1, true))
    assert.is_true(vim.api.nvim_strwidth(text) <= brief.WIDTH)
  end)

  it("counts the other steps when the first has no short name", function()
    local steps =
      { { name = "Answer Claire, after your yes" }, { name = "Skip" }, { name = "Open" } }
    assert.equal("Enter answer claire · 2-3 more · j k scroll · q back", brief.footer(steps))
  end)

  it("mentions no numbers when there is a single step", function()
    assert.equal("Enter open · j k scroll · q back", brief.footer({ { name = "Open" } }))
  end)
end)

describe("the brief of a row", function()
  local brief = require("yggdrasil.queue.actions.brief")
  local row = {
    id = "HAL-1",
    key = "HAL-1",
    label = "HAL-1",
    summary = "Vows",
    why = { "Claire asked: Which song?", "To-Do" },
    mention = {
      author = "Claire",
      ask = "Which song?",
      comment = "9",
      at = NOW - 3 * 3600,
      text = { "The hall is booked.", "Which song?" },
    },
  }

  local function doc(text)
    return {
      type = "doc",
      content = { { type = "paragraph", content = { { type = "text", text = text } } } },
    }
  end

  local function at(page, text)
    for index, line in ipairs(page.lines) do
      if line:find(text, 1, true) then
        return index
      end
    end
  end

  it("says what Claire asks before anything Inde can do about it", function()
    local page = brief.page(row, { "Draft an answer", "Open the ticket" }, { loading = true }, NOW)
    local asked, enter = assert(at(page, "Claire asks you, 3 hours ago")), assert(at(page, "Enter"))
    assert.is_true(asked < at(page, "The hall is booked."))
    assert.is_true(at(page, "Which song?") < enter)
    assert.equal(1, page.steps[enter])
    assert.equal(2, page.steps[enter + 1])
    assert.is_truthy(at(page, "Reading the rest"))
    assert.is_nil(at(page, "Claire asked"))
  end)

  it("tells the ticket and leaves out the comment already shown", function()
    local ticket = brief.ticket({
      fields = {
        summary = "Vows under the Haligtree",
        status = { name = "To-Do" },
        assignee = { accountId = INDE, displayName = "Inde" },
        reporter = { displayName = "Malenia" },
        description = doc("Pick the song for the first dance."),
        comment = {
          comments = {
            { id = "8", author = { displayName = "Leon" }, body = doc("I bring the cake.") },
            { id = "9", author = { displayName = "Claire" }, body = doc("Which song?") },
          },
        },
      },
    }, INDE)
    local page = brief.page(row, { "Draft an answer" }, { ticket = ticket }, NOW)
    assert.is_truthy(at(page, "To-Do · yours · reported by Malenia"))
    assert.is_truthy(at(page, "Pick the song"))
    assert.is_truthy(at(page, "I bring the cake."))
    assert.is_nil(at(page, " Claire,"))
    assert.is_nil(brief.ticket(nil, INDE))
  end)

  it("tells what the reviewer wants and which checks failed", function()
    local pull = assert(brief.pull(vim.json.encode({
      number = 7,
      title = "Letter",
      author = { login = "inde" },
      baseRefName = "main",
      body = "A love letter",
      statusCheckRollup = { { name = "tests", conclusion = "FAILURE" }, { name = "lint" } },
      latestReviews = {
        { state = "CHANGES_REQUESTED", author = { login = "malenia" }, body = "Sign it." },
      },
    })))
    local mine = { label = "HAL-1", summary = "Letter", why = { "CI failed on #7" } }
    local page = brief.page(mine, { "Open the failed run" }, { pull = pull }, NOW)
    assert.is_truthy(at(page, "malenia wants changes"))
    assert.is_truthy(at(page, "Sign it."))
    assert.is_truthy(at(page, "Failed: tests"))
    assert.is_nil(brief.pull("Wesker cut the line"))
  end)

  it("never runs wider than its page", function()
    for _, line in ipairs(brief.wrap(("love "):rep(60) .. ("x"):rep(200), 40)) do
      assert.is_true(vim.api.nvim_strwidth(line) <= 40)
    end
  end)
end)
