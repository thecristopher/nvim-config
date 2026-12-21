local github = require("yggdrasil.reviews.github")
local url = "https://github.com/terrasave/playlist/pull/42"
local function review(state, oid, author)
  return {
    id = "review42",
    author = { login = author or "claire" },
    submittedAt = "2026-01-01",
    state = state,
    commit = { oid = oid or "abc123" },
    url = url .. "#pullrequestreview-42",
    body = "Check the encore.",
    comments = { nodes = { { path = "playlist.lua", body = "Keep the first track." } } },
  }
end

local function page(nodes, more)
  return {
    data = {
      viewer = { login = "claire" },
      repository = {
        pullRequest = {
          state = "OPEN",
          url = url,
          headRefName = "feature/HAL-42-playlist",
          title = "HAL-42 Love songs",
          author = { login = "inde" },
          headRefOid = "abc123",
          reviews = { nodes = nodes, pageInfo = { hasNextPage = more or false } },
        },
      },
    },
  }
end
local function snapshot(nodes)
  return github.snapshot({ page(nodes) }, url)
end

describe("review decisions", function()
  it("ignores another reviewer's approval and a pending draft", function()
    local item = snapshot({ review("APPROVED", nil, "malenia"), review("PENDING") })
    assert.is_nil(item.decision)
    assert.is_truthy(github.prompt(item):find("/pr-review " .. url, 1, true))
  end)

  it("checks all pages before deciding whether to start Claude", function()
    local item = github.snapshot({ page({}, true), page({ review("COMMENTED") }) }, url)
    assert.is_nil(github.prompt(item))
    assert.is_nil(item.decision)
    assert.has_error(function()
      github.snapshot({ page({}, true) }, url)
    end)
  end)

  it("keeps a newer request for changes through a subsequent comment", function()
    local item = snapshot({ review("APPROVED"), review("CHANGES_REQUESTED"), review("COMMENTED") })
    assert.equal("CHANGES_REQUESTED", item.decision.state)
    assert.is_nil(github.prompt(item))
  end)

  it("checks the delta after new work and skips merged and own PRs", function()
    local item = snapshot({ review("CHANGES_REQUESTED", "ffeedd") })
    assert.is_nil(item.decision)
    assert.is_truthy(github.prompt(item):find("--recheck previous ffeedd", 1, true))
    item.open = false
    assert.is_nil(github.prompt(item))
    item.open = true
    item.author = item.viewer
    assert.is_nil(github.prompt(item))
  end)
end)

describe("published review to Jira", function()
  local jira = require("yggdrasil.jira")
  local client = require("yggdrasil.jira.client")
  local bridge = require("yggdrasil.reviews.jira")
  local original, item, issue, transitions, calls, latest, message, problem, cfg
  local function request(method, path, body, done)
    calls[#calls + 1] = { method = method, path = path, body = body }
    if method == "GET" then
      if path:find("/transitions", 1, true) then
        return done({ transitions = transitions })
      end
      return done(issue)
    end
    if body.properties then
      local prop = body.properties[1]
      issue.properties[prop.key] = prop.value
    end
    done({})
  end
  local function sync()
    bridge.sync(item, function(msg, err)
      message, problem = msg, err
    end)
  end
  before_each(function()
    original = {
      session = client.session,
      connection = jira.connection,
      refresh = jira.refresh,
      read = github.read,
    }
    item = snapshot({ review("APPROVED") })
    latest = item
    calls, message, problem = {}, nil, nil
    cfg = { site = "https://terrasave.atlassian.net", review_accounts = { inde = "inde-id" } }
    issue = {
      key = "HAL-42",
      properties = {},
      fields = {
        status = { name = "In Review" },
        assignee = vim.NIL,
      },
    }
    transitions = {
      { id = "81", to = { name = "Ready for staging" } },
      {
        id = "26",
        to = { name = "In Progress" },
      },
    }
    rawset(client, "session", function(_, done)
      done(request)
    end)
    rawset(jira, "connection", function()
      return cfg
    end)
    rawset(jira, "refresh", function() end)
    rawset(github, "read", function(_, done)
      done(latest)
    end)
  end)
  after_each(function()
    rawset(client, "session", original.session)
    rawset(jira, "connection", original.connection)
    rawset(jira, "refresh", original.refresh)
    rawset(github, "read", original.read)
  end)

  it("sends a single transition with the review and ignores a retry", function()
    sync()
    assert.is_nil(problem)
    assert.equal("HAL-42 · Ready for Staging", message)
    assert.equal(3, #calls)
    assert.equal("POST", calls[3].method)
    assert.equal("issue/HAL-42/transitions", calls[3].path)
    local body = calls[3].body
    assert.equal("81", body.transition.id)
    assert.is_truthy(vim.inspect(body.update.comment):find("Check the encore.", 1, true))
    sync()
    assert.equal(4, #calls)
    assert.equal("GET", calls[4].method)
  end)

  it("returns work to Inde and includes the requested inline correction", function()
    item.decision.state = "CHANGES_REQUESTED"
    sync()
    assert.is_nil(problem)
    assert.equal("issue/HAL-42/assignee", calls[3].path)
    assert.equal("inde-id", calls[3].body.accountId)
    assert.equal("26", calls[4].body.transition.id)
    assert.is_truthy(vim.inspect(calls[4].body):find("Keep the first track.", 1, true))
  end)

  it("comments once when the issue already has the target status", function()
    issue.fields.status.name = "Ready for Staging"
    sync()
    assert.equal("PUT", calls[2].method)
    assert.is_nil(calls[2].body.transition)
    assert.is_truthy(calls[2].body.update.comment)
  end)

  it("does not guess among tickets, transitions or closed work", function()
    item.title = "HAL-53"
    sync()
    assert.equal(0, #calls)
    item.title = "Playlist"
    transitions = {}
    sync()
    assert.equal(2, #calls)
    assert.is_truthy(problem)
    issue.fields.status.statusCategory = { key = "done" }
    sync()
    assert.equal(3, #calls)
    assert.equal("GET", calls[3].method)
  end)

  it("stops before reassignment if the GitHub head changed", function()
    item.decision.state = "CHANGES_REQUESTED"
    latest = vim.deepcopy(item)
    latest.head = "654321"
    sync()
    assert.is_truthy(problem)
    assert.equal(2, #calls)
  end)
end)

describe("Reviews picker lifecycle", function()
  local original, flow, bridge, seen, clicked, prompts, current
  before_each(function()
    bridge = require("yggdrasil.reviews.jira")
    original = {
      loaded = package.loaded["yggdrasil.reviews.flow"],
      terminal = package.loaded["claudecode.terminal"],
      executable = vim.fn.executable,
      open = vim.ui.open,
      read = github.read,
      sync = bridge.sync,
      notify = vim.notify,
    }
    package.loaded["yggdrasil.reviews.flow"] = nil
    flow = require("yggdrasil.reviews.flow")
    seen, clicked, prompts, current = {}, {}, {}, snapshot({})
    rawset(vim, "notify", function() end)
    rawset(vim.fn, "executable", function()
      return 1
    end)
    rawset(vim.ui, "open", function(link)
      table.insert(clicked, link)
    end)
    rawset(github, "read", function(_, cb)
      cb(current)
    end)
    rawset(bridge, "sync", function(item, cb)
      table.insert(seen, item.decision.id)
      cb("Synced")
    end)
    package.loaded["claudecode.terminal"] = {
      get_active_terminal_bufnr = function()
        return nil
      end,
      open = function(_, prompt)
        table.insert(prompts, prompt)
      end,
    }
  end)
  after_each(function()
    package.loaded["yggdrasil.reviews.flow"] = original.loaded
    package.loaded["claudecode.terminal"] = original.terminal
    rawset(vim.fn, "executable", original.executable)
    rawset(vim.ui, "open", original.open)
    rawset(github, "read", original.read)
    rawset(bridge, "sync", original.sync)
    rawset(vim, "notify", original.notify)
  end)

  it("starts once and only syncs Claire's new published decision", function()
    local terminal = package.loaded["claudecode.terminal"]
    terminal.get_active_terminal_bufnr = function()
      return #prompts > 0 and 1 or nil
    end
    flow.open(url, true)
    flow.open(url, false)
    assert.same({ url }, clicked)
    assert.equal(1, #prompts)
    assert.equal(0, #seen)
    current = snapshot({ review("APPROVED") })
    flow.poll()
    flow.open(url, false)
    assert.same({ "review42" }, seen)
  end)

  it("does not replay existing approvals or transfer a watch to another revision", function()
    current = snapshot({ review("APPROVED") })
    flow.open(url, true)
    current.head = "123456"
    current.decision.id = "review43"
    flow.poll()
    assert.equal(0, #seen)
    assert.equal(0, #prompts)
  end)
end)
