local actions = require("yggdrasil.jira.actions.route")

local utils = require("yggdrasil.utils")

local CLONES = { "/lands/haligtree", "/lands/terrasave", "/old/love-notes", "/new/love-notes" }

local function paragraph(...)
  return { type = "doc", content = { { type = "paragraph", content = { ... } } } }
end

describe("the repository a ticket names", function()
  it("finds the clone whatever the case of its name", function()
    assert.equal("/lands/haligtree", actions.only_clone({ "Haligtree" }, CLONES))
  end)

  it("ignores repositories that are not cloned", function()
    assert.equal("/lands/haligtree", actions.only_clone({ "haligtree", "volcano-manor" }, CLONES))
    assert.is_nil(actions.only_clone({ "volcano-manor" }, CLONES))
  end)

  it("picks none when two clones fit", function()
    assert.is_nil(actions.only_clone({ "haligtree", "terrasave" }, CLONES))
    assert.is_nil(actions.only_clone({ "love-notes" }, CLONES))
  end)

  it("trusts an analysis only when it names a single repository", function()
    assert.equal("/lands/haligtree", actions.from_analysis({ repos = { "haligtree" } }, CLONES))
    assert.is_nil(actions.from_analysis({ repos = { "haligtree", "volcano-manor" } }, CLONES))
    assert.is_nil(actions.from_analysis({ repos = vim.NIL }, CLONES))
    assert.is_nil(actions.from_analysis(nil, CLONES))
  end)

  it("reads links, cards and plain text once each", function()
    local link = "https://github.com/malenia/haligtree/blob/main/letter.ts#L7"
    local body = paragraph(
      { type = "text", text = "here", marks = { { type = "link", attrs = { href = link } } } },
      { type = "inlineCard", attrs = { url = "https://github.com/claire/terrasave" } },
      { type = "text", text = "Repo: https://github.com/malenia/haligtree." },
      { type = "text", text = "git@github.com:inde/love-notes.git" }
    )
    assert.same({ "haligtree", "terrasave", "love-notes" }, actions.linked_repos(body))
  end)

  it("finds no links in an empty description", function()
    assert.same({}, actions.linked_repos(vim.NIL))
    assert.same({}, actions.linked_repos(nil))
  end)

  it("believes the title before the links in the description", function()
    local both = paragraph({
      type = "text",
      text = "https://github.com/malenia/haligtree https://github.com/claire/terrasave",
    })
    local function find(summary, labels)
      return actions.from_fields({ summary = summary, labels = labels, description = both }, CLONES)
    end
    assert.equal("/lands/terrasave", find("[terrasave] Fix the anniversary note"))
    assert.equal("/lands/haligtree", find("The vows are late", { "KTLO", "haligtree" }))
    assert.is_nil(find("The haligtree blooms late"))
    assert.is_nil(actions.from_fields(nil, CLONES))
  end)

  it("offers the suggested clone first", function()
    assert.same({ "b", "a", "c" }, actions.offer({ "a", "b", "c" }, "b"))
    assert.same({ "a", "b" }, actions.offer({ "a", "b" }))
  end)
end)

describe("traveling to a ticket", function()
  local NAMES =
    { "repos", "desk", "utils", "progress", "jira.client", "jira.route", "state", "git" }
  local jira, before, select, opened, offered, saved, analysis, answers, reads

  local function module(name)
    return "yggdrasil." .. name
  end

  local function describes(repo)
    return { fields = { description = paragraph({ type = "text", text = repo }) } }
  end

  before_each(function()
    before, opened, offered, reads = {}, {}, nil, {}
    saved, analysis, answers = { HAL = "/lands/terrasave" }, nil, {}
    for _, name in ipairs(NAMES) do
      before[name] = package.loaded[module(name)]
    end
    before.jira = package.loaded["yggdrasil.jira"]
    package.loaded["yggdrasil.jira.route"] = nil
    package.loaded["yggdrasil.jira"] = nil
    package.loaded["yggdrasil.repos"] = {
      is_repo = function(dir)
        return vim.tbl_contains(CLONES, dir)
      end,
      list = function()
        return CLONES
      end,
      open = function(dir)
        table.insert(opened, dir)
      end,
    }
    package.loaded["yggdrasil.git"] = {
      repo = function()
        return "/elsewhere"
      end,
    }
    package.loaded["yggdrasil.desk"] = {
      state_dir = function()
        return "/desk"
      end,
      config = function()
        return { repos_dir = "/lands" }
      end,
    }
    package.loaded["yggdrasil.utils"] = setmetatable({
      read_json_state = function(path)
        if path:find("/desk/", 1, true) then
          return analysis
        end
        return saved
      end,
    }, { __index = utils })
    package.loaded["yggdrasil.state"] = {
      update = function(_, change, done)
        saved = change(saved)
        done(true)
      end,
    }
    package.loaded["yggdrasil.progress"] = {
      start = function()
        return { done = function() end, fail = function() end }
      end,
    }
    package.loaded["yggdrasil.jira.client"] = {
      session = function(_, done)
        done(function(_, path, _, callback)
          table.insert(reads, path)
          table.insert(answers, callback)
        end)
      end,
    }
    select = vim.ui.select
    rawset(vim.ui, "select", function(items, _, choose)
      offered = items
      choose(items[1])
    end)
    jira = require("yggdrasil.jira")
    rawset(jira, "connection", function()
      return { site = "https://haligtree.atlassian.net" }
    end)
  end)

  after_each(function()
    rawset(vim.ui, "select", select)
    for _, name in ipairs(NAMES) do
      package.loaded[module(name)] = before[name]
    end
    package.loaded["yggdrasil.jira"] = before.jira
  end)

  it("goes where the description points, not where the project is mapped", function()
    jira.ticket("HAL-7")
    answers[1](describes("https://github.com/malenia/haligtree"))
    assert.same({ "/lands/haligtree" }, opened)
    assert.is_nil(offered)
  end)

  it("remembers the description's answer for the next visit", function()
    jira.ticket("HAL-7")
    answers[1](describes("https://github.com/malenia/haligtree"))
    jira.ticket("HAL-7")
    assert.equal(1, #reads)
    assert.equal(2, #opened)
  end)

  it("reads the ticket again once an analysis wrote in it", function()
    jira.ticket("HAL-7")
    answers[1](describes("https://github.com/malenia/haligtree"))
    jira.ticket("HAL-7", nil, true)
    answers[2]({ fields = { summary = "[terrasave] Vows" } })
    assert.same({ "/lands/haligtree", "/lands/terrasave" }, opened)
  end)

  it("goes to the analyzed repository without asking Jira", function()
    analysis = { repos = { "haligtree" } }
    jira.ticket("HAL-7")
    assert.same({ "/lands/haligtree" }, opened)
    assert.equal(0, #reads)
  end)

  it("prefers the clone Claire chose for that ticket", function()
    saved["HAL-7"] = "/new/love-notes"
    analysis = { repos = { "haligtree" } }
    jira.ticket("HAL-7")
    assert.same({ "/new/love-notes" }, opened)
  end)

  it("asks with the project's clone first and saves it for the ticket alone", function()
    jira.ticket("HAL-7")
    answers[1](nil, "Jira request failed")
    assert.equal("/lands/terrasave", assert(offered)[1])
    assert.same({ HAL = "/lands/terrasave", ["HAL-7"] = "/lands/terrasave" }, saved)
    assert.same({ "/lands/terrasave" }, opened)
  end)

  it("drops the late answer of a ticket Inde already left", function()
    jira.ticket("HAL-7")
    jira.ticket("HAL-8")
    answers[2](describes("https://github.com/claire/terrasave"))
    answers[1](describes("https://github.com/malenia/haligtree"))
    assert.same({ "/lands/terrasave" }, opened)
  end)

  it("still travels by project for the numbered shortcuts", function()
    jira.project("HAL")
    assert.same({ "/lands/terrasave" }, opened)
  end)
end)
