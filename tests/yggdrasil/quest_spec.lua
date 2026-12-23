local clone = require("yggdrasil.quest.clone")
local store = require("yggdrasil.quest.store")
local talk = require("yggdrasil.quest.talk")

local function wait(what, done)
  assert.is_true(vim.wait(8000, done, 10), what)
end

local function git(dir, ...)
  local argv = { "git", "-C", dir, "-c", "user.name=Inde", "-c", "user.email=inde@graceful.love" }
  local result = vim.system(vim.list_extend(argv, { ... }), { text = true }):wait()
  assert.equal(0, result.code, result.stderr)
  return vim.trim(result.stdout)
end

describe("a clone before the work", function()
  local root, origin, mine

  before_each(function()
    root = vim.fn.tempname()
    origin, mine = root .. "/origin", root .. "/vows"
    vim.fn.mkdir(origin, "p")
    git(origin, "init", "-q", "-b", "staging")
    vim.fn.writefile({ "roses" }, origin .. "/letter.txt")
    git(origin, "add", ".")
    git(origin, "commit", "-qm", "Start the letter")
    git(root, "clone", "-q", origin, mine)
    vim.fn.writefile({ "roses", "and gold" }, origin .. "/letter.txt")
    git(origin, "commit", "-qam", "Add gold")
  end)
  after_each(function()
    vim.fn.delete(root, "rf")
  end)

  local function prepare()
    local place, problem, answered
    clone.prepare(mine, "HAL-1", function(found, why)
      place, problem, answered = found, why, true
    end)
    wait("the clone answers", function()
      return answered
    end)
    return place, problem
  end

  it("moves to staging and brings in what Malenia merged", function()
    git(mine, "switch", "-qc", "feature/HAL-9-other")
    assert.same({ branch = "staging", base = "staging" }, prepare())
    assert.equal(git(origin, "rev-parse", "HEAD"), git(mine, "rev-parse", "HEAD"))
  end)

  it("leaves uncommitted work where it is", function()
    git(mine, "switch", "-qc", "feature/HAL-9-other")
    vim.fn.writefile({ "a draft for Claire" }, mine .. "/letter.txt")
    local place, problem = prepare()
    assert.is_nil(place)
    assert.is_truthy(problem:find("uncommitted changes on feature/HAL-9-other", 1, true))
    assert.equal("feature/HAL-9-other", git(mine, "symbolic-ref", "--short", "HEAD"))
  end)

  it("stays on the ticket's own branch", function()
    git(mine, "switch", "-qc", "feature/HAL-1-vows")
    assert.same({ branch = "feature/HAL-1-vows" }, prepare())
  end)

  it("never merges a staging that went its own way", function()
    vim.fn.writefile({ "only mine" }, mine .. "/note.txt")
    git(mine, "add", ".")
    git(mine, "commit", "-qm", "Local note")
    local before = git(mine, "rev-parse", "HEAD")
    local place, problem = prepare()
    assert.is_nil(place)
    assert.is_truthy(problem:find("git merge failed", 1, true))
    assert.equal(before, git(mine, "rev-parse", "HEAD"))
  end)
end)

describe("a quest from the analysis to QA", function()
  local quest = require("yggdrasil.quest")
  local path, bin, state, stubbed, ticket, pull
  local URL = "https://github.com/haligtree/vows/pull/7"

  local function stub(name, fields)
    stubbed[name] = package.loaded[name] or false
    package.loaded[name] = fields
  end

  before_each(function()
    path, bin, state, stubbed = vim.env.PATH, vim.fn.tempname(), vim.env.XDG_STATE_HOME, {}
    vim.env.XDG_STATE_HOME = vim.fn.tempname()
    vim.fn.mkdir(bin, "p")
    vim.fn.mkdir(vim.fn.stdpath("state"), "p")
    vim.fn.writefile({ "#!/bin/sh", 'echo "$@" >> "$0.args"', "exec cat" }, bin .. "/claude")
    vim.fn.writefile({ "#!/bin/sh", 'cat "$0.json"' }, bin .. "/gh")
    vim.uv.fs_chmod(bin .. "/claude", 493)
    vim.uv.fs_chmod(bin .. "/gh", 493)
    vim.env.PATH = bin .. ":" .. path
    talk.GOODBYE_MS = 10
    ticket = { status = "Planning", category = "indeterminate", assignee = "inde", owner = "Inde" }
    pull = function(raw)
      vim.fn.writefile({ vim.json.encode(raw) }, bin .. "/gh.json")
    end
    stub("yggdrasil.quest.jira", {
      read = function(_, done)
        done(ticket, "inde")
      end,
      to_review = function(_, done)
        ticket.status = "Code Review"
        done("moved")
      end,
    })
    stub("yggdrasil.queue", { refresh = function() end })
    stub("yggdrasil.jira", { refresh = function() end, list = function() end })
    stub("yggdrasil.banner", { show = function() end })
    stub("yggdrasil.hud", { open = function() end })
  end)
  after_each(function()
    for key in pairs(talk.all()) do
      require("yggdrasil.claude_panel.tab").finish(key)
    end
    wait("every Claude leaves", function()
      return next(talk.all()) == nil
    end)
    for name, module in pairs(stubbed) do
      package.loaded[name] = module or nil
    end
    vim.env.PATH, vim.env.XDG_STATE_HOME = path, state
    vim.cmd("silent! tabonly!")
    vim.fn.delete(bin, "rf")
  end)

  local function stop(key)
    talk.on_event({ hook = "Stop", session = talk.get(key).session })
  end

  local function closed(key)
    wait(key .. " closes", function()
      return talk.get(key) == nil and #vim.api.nvim_list_tabpages() == 1
    end)
  end

  it("closes Claude once Claire has the delegated ticket", function()
    quest.analyze("HAL-1", false)
    stop("HAL-1")
    assert.is_nil(talk.get("HAL-1").leaving)
    ticket = { status = "Refined", category = "indeterminate", assignee = "claire" }
    stop("HAL-1")
    closed("HAL-1")
    assert.is_nil(store.get("HAL-1"))
  end)

  it("goes on to build what Inde keeps", function()
    local built
    local build = quest.build
    rawset(quest, "build", function(key)
      built = key
    end)
    quest.analyze("HAL-1", true)
    ticket.status = "In Progress"
    stop("HAL-1")
    wait("the build starts", function()
      return built == "HAL-1"
    end)
    rawset(quest, "build", build)
    assert.equal("implement", store.get("HAL-1").stage)
  end)

  it("reviews a published PR, then hands it to QA once it is merged", function()
    quest.setup()
    local place = vim.fn.getcwd()
    vim.api.nvim_exec_autocmds("User", {
      pattern = "YggdrasilPublished",
      data = { root = place, branch = "feature/HAL-1-vows", head = "abc", url = URL },
    })
    wait("the review", function()
      return (store.get("HAL-1") or {}).stage == "review"
    end)
    assert.same({ URL }, store.get("HAL-1").prs)

    pull({ state = "MERGED", baseRefName = "staging" })
    quest.watch()
    wait("the hand off", function()
      return (store.get("HAL-1") or {}).asked == true
    end)
    assert.equal("staging", store.get("HAL-1").base)
    assert.equal(1, #vim.api.nvim_list_tabpages())

    stop("HAL-1")
    assert.is_true(quest.quests()["HAL-1"].waiting)

    ticket = { status = "Ready for QA/QC", category = "indeterminate", assignee = "guru" }
    stop("HAL-1")
    closed("HAL-1")
    assert.is_nil(store.get("HAL-1"))
    assert.same({}, quest.quests())
  end)

  it("goes back to building when the PR is closed without merging", function()
    store.update("HAL-1", function()
      return { stage = "review", at = 0, prs = { URL } }
    end)
    pull({ state = "CLOSED", baseRefName = "staging" })
    -- the test before asked GitHub a moment ago
    package.loaded["yggdrasil.quest"] = nil
    require("yggdrasil.quest").watch()
    package.loaded["yggdrasil.quest"] = quest
    wait("the step back", function()
      return store.get("HAL-1").stage == "implement"
    end)
    assert.is_nil(store.get("HAL-1").prs)
  end)
end)

describe("a ticket picked from the whole Jira list", function()
  it("asks Inde who takes it before any repository opens", function()
    local names = { "yggdrasil.queue.brief", "yggdrasil.jira" }
    local before = {}
    for _, name in ipairs(names) do
      before[name] = package.loaded[name] or false
    end
    local steps, traveled = nil, false
    package.loaded["yggdrasil.queue.brief"] = {
      open = function(_, offered)
        steps = offered
      end,
    }
    package.loaded["yggdrasil.jira"] = {
      ticket = function()
        traveled = true
      end,
    }
    local ok, err = pcall(require("yggdrasil.queue").take, {
      key = "HAL-1",
      project = "HAL",
      summary = "Vows",
      status = "To-Do",
      category = "new",
    })
    for name, module in pairs(before) do
      package.loaded[name] = module or nil
    end
    assert(ok, err)
    steps = assert(steps)
    assert.is_truthy(steps[1].name:find("It is for me: analyze it", 1, true))
    assert.is_truthy(steps[2].name:find("to delegate", 1, true))
    assert.is_false(traveled)
  end)
end)
