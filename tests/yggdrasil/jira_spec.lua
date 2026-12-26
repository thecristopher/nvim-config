local actions = require("yggdrasil.jira.actions")
local panel = require("yggdrasil.jira.panel")

describe("Jira work queue", function()
  it("queries the signed in user's unfinished work with enhanced pagination", function()
    local query = actions.query("claire-page-2")
    assert.is_truthy(query.jql:find("assignee = currentUser()", 1, true))
    assert.is_truthy(query.jql:find("statusCategory != Done", 1, true))
    assert.equal("claire-page-2", query.nextPageToken)
    assert.equal(100, query.maxResults)
  end)

  it("normalizes only fields needed for Malenia's work queue", function()
    assert.same(
      {
        key = "HAL-1",
        summary = "Anniversary playlist",
        project = "HAL",
        status = "In progress",
        category = "indeterminate",
        due = "2026-12-19",
        priority = "High",
      },
      actions.issue({
        key = "HAL-1",
        fields = {
          summary = "Anniversary playlist",
          project = { key = "HAL" },
          duedate = "2026-12-19",
          status = { name = "In progress", statusCategory = { key = "indeterminate" } },
          priority = { name = "High" },
          description = "Private letter to Inde",
        },
      })
    )
    assert.is_nil(actions.issue({ fields = {} }))
  end)

  it("counts overdue calendar dates and excludes completed work", function()
    local counts = actions.metrics({
      { project = "HAL", category = "indeterminate", due = "2026-12-19" },
      { project = "HAL", category = "new", due = "2026-12-20" },
      { project = "RE", category = "new" },
      { project = "RE", category = "done", due = "2026-01-01" },
    }, "2026-12-20")
    assert.same({ pending = 3, active = 1, overdue = 1, projects = { HAL = 2, RE = 1 } }, counts)
  end)

  it("discovers Claude's connection without executing the helper", function()
    local helper =
      '\nSITE="https://terrasave.atlassian.net"\nEMAIL="claire@terrasave.org"\nSERVICE="jira-token"\n'
    local cfg = assert(actions.connection(nil, helper))
    assert.equal("https://terrasave.atlassian.net", cfg.site)
    assert.equal("claire@terrasave.org", cfg.email)
    assert.equal("jira-token", cfg.service)
    assert.is_nil(
      actions.connection({ site = "http://terrasave.org", email = "Claire", service = "jira" })
    )
    assert.is_nil(actions.connection({
      site = "https://terrasave.org/other",
      email = "Claire",
      service = "jira",
    }))
    assert.is_nil(actions.connection())
  end)

  it("keeps project shortcuts visible before a long issue list", function()
    local issues = {}
    for i = 1, 37 do
      issues[i] =
        { key = "HAL-" .. i, project = "HAL", status = "To do", summary = "Playlist " .. i }
    end
    local lines, rows, projects = panel.content(issues, { fetched = 1 })
    assert.equal("HAL", projects[1])
    assert.equal("[1] HAL (37)", lines[4])
    assert.equal("HAL-1", rows[6].key)
    assert.equal(37, vim.tbl_count(rows))
  end)

  it("distinguishes loading, empty work and a failed refresh", function()
    local loading = panel.content(nil, { running = true })
    assert.equal("Loading assigned work…", loading[#loading])
    local empty = panel.content({}, {})
    assert.equal("No pending work.", empty[#empty])
    local failed = panel.content({}, { error = "Connection unavailable" })
    assert.is_true(vim.tbl_contains(failed, "Connection unavailable"))
  end)
end)

describe("Jira transport", function()
  local system, calls, responses
  local platform = require("yggdrasil.platform")
  local name, has = platform.name, platform.has
  local cfg = {
    site = "https://terrasave.atlassian.net",
    email = "claire@terrasave.org",
    service = "jira-token",
  }
  before_each(function()
    system, calls, responses = vim.system, {}, {}
    rawset(platform, "name", function()
      return "mac"
    end)
    rawset(platform, "has", function()
      return true
    end)
    rawset(vim, "system", function(command, opts, done)
      calls[#calls + 1] = { command = command, opts = opts }
      local response = table.remove(responses, 1)
      if command[1] == "curl" and response.code == 0 then
        response.stdout = response.stdout .. "\n200"
      end
      done(response)
      return { kill = function() end }
    end)
  end)
  after_each(function()
    platform.name, platform.has = name, has
    rawset(vim, "system", system)
  end)

  local function fetch()
    local complete, issues, failure
    require("yggdrasil.jira.client").fetch(cfg, function(value, err)
      complete, issues, failure = true, value, err
    end)
    assert.is_true(vim.wait(1000, function()
      return complete
    end, 5))
    return issues, failure
  end

  it("reads all pages, deduplicates issues and keeps credentials out of argv", function()
    responses = {
      { code = 0, stdout = "claire-test-token\n" },
      {
        code = 0,
        stdout = vim.json.encode({ issues = { { key = "HAL-1" } }, nextPageToken = "page2" }),
      },
      {
        code = 0,
        stdout = vim.json.encode({
          issues = { { key = "HAL-1" }, { key = "HAL-2" } },
          isLast = true,
        }),
      },
    }
    local issues, err = fetch()
    assert.is_nil(err)
    assert.equal(2, #issues)
    assert.equal(3, #calls)
    assert.is_falsy(table.concat(calls[2].command, " "):find("claire-test-token", 1, true))
    assert.is_truthy(calls[2].opts.stdin:find("claire-test-token", 1, true))
    assert.is_true(vim.tbl_contains(calls[2].command, "--disable"))
  end)

  it("falls back to the variable when Inde's secret-tool has no token", function()
    rawset(platform, "name", function()
      return "linux"
    end)
    vim.env.YGG_SPEC_JIRA_TOKEN = "inde-test-token"
    cfg.token_env = "YGG_SPEC_JIRA_TOKEN"
    responses = {
      { code = 1, stdout = "" },
      { code = 0, stdout = vim.json.encode({ issues = {}, isLast = true }) },
    }
    local issues, err = fetch()
    vim.env.YGG_SPEC_JIRA_TOKEN = nil
    cfg.token_env = nil
    assert.is_nil(err)
    assert.same({}, issues)
    assert.equal("secret-tool", calls[1].command[1])
    assert.is_falsy(table.concat(calls[2].command, " "):find("inde-test-token", 1, true))
    assert.is_truthy(calls[2].opts.stdin:find("inde-test-token", 1, true))
  end)

  it("fails repeated cursors instead of returning partial metrics", function()
    responses = {
      { code = 0, stdout = "claire-test-token" },
      { code = 0, stdout = '{"issues":[],"nextPageToken":"again"}' },
      { code = 0, stdout = '{"issues":[],"nextPageToken":"again"}' },
    }
    local issues, err = fetch()
    assert.is_nil(issues)
    assert.is_truthy(err:find("pagination", 1, true))
  end)

  it("does not expose response bodies or credentials on authentication failure", function()
    responses = {
      { code = 0, stdout = "claire-test-token" },
      { code = 22, stdout = "Private server response" },
    }
    local issues, err = fetch()
    assert.is_nil(issues)
    assert.is_falsy(err:find("Private", 1, true))
    assert.is_falsy(err:find("claire-test-token", 1, true))
  end)

  it("stops before HTTP when Keychain access is denied", function()
    responses = { { code = 1, stdout = "" } }
    local issues, err = fetch()
    assert.is_nil(issues)
    assert.is_truthy(err:find("Keychain", 1, true))
    assert.equal(1, #calls)
  end)
end)

describe("Jira in the Atlas landing screen", function()
  it("includes cached Jira work when the HUD uses an overview snapshot", function()
    local items = require("yggdrasil.hud.items")
    local jira, projects, trophies =
      package.loaded["yggdrasil.jira"], items.projects, items.trophies
    local approval = require("yggdrasil.approval")
    local bond = approval.hub_item
    local called = 0
    package.loaded["yggdrasil.jira"] = {
      hub_item = function()
        called = called + 1
        return { name = "Jira", count = 37, desc = "Cached work" }
      end,
    }
    rawset(items, "projects", function()
      return {}
    end)
    rawset(items, "trophies", function()
      return {}
    end)
    rawset(approval, "hub_item", function()
      return nil
    end)
    local ok, err = pcall(function()
      local tabs = items.atlas_tabs({ active = {}, paths = {}, by_path = {} })
      local found = vim.tbl_filter(function(item)
        return item.name == "Jira"
      end, tabs[1].items)
      assert.equal(1, #found)
      assert.equal(37, found[1].count)
      assert.equal(1, called)
    end)
    package.loaded["yggdrasil.jira"] = jira
    rawset(items, "projects", projects)
    rawset(items, "trophies", trophies)
    rawset(approval, "hub_item", bond)
    assert.is_true(ok, tostring(err))
  end)
end)
