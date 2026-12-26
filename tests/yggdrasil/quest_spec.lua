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
  local path = vim.env.PATH

  -- what GitHub says about the PRs of any branch
  local function pulls(list)
    vim.fn.writefile({ vim.json.encode(list) }, root .. "/pulls.json")
  end

  before_each(function()
    root = vim.fn.tempname()
    origin, mine = root .. "/origin", root .. "/vows"
    vim.fn.mkdir(root .. "/bin", "p")
    vim.fn.writefile(
      { "#!/bin/sh", ("cat '%s/pulls.json' 2>/dev/null"):format(root) },
      root .. "/bin/gh"
    )
    vim.fn.setfperm(root .. "/bin/gh", "rwxr-xr-x")
    vim.env.PATH = root .. "/bin:" .. path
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
    vim.env.PATH = path
    vim.fn.delete(root, "rf")
  end)

  -- a branch with a vow of its own, and the clone back on staging
  local function vow(name)
    git(mine, "switch", "-qc", name)
    vim.fn.writefile({ name }, mine .. "/vow.txt")
    git(mine, "add", ".")
    git(mine, "commit", "-qm", "Add a vow")
    local tip = git(mine, "rev-parse", "HEAD")
    git(mine, "switch", "-q", "staging")
    return tip
  end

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

  it("goes back to the branch Inde already had", function()
    git(mine, "switch", "-qc", "feature/HAL-1-vows")
    git(mine, "switch", "-q", "staging")
    assert.same({ branch = "feature/HAL-1-vows" }, prepare())
    assert.equal("feature/HAL-1-vows", git(mine, "symbolic-ref", "--short", "HEAD"))
  end)

  it("starts over from staging once Inde's branch was squashed there", function()
    local tip = vow("feature/HAL-1-vows")
    pulls({ { state = "MERGED", baseRefName = "staging", headRefOid = tip } })
    local fresh = { branch = "staging", base = "staging", merged = { "feature/HAL-1-vows" } }
    assert.same(fresh, prepare())
    git(mine, "switch", "-q", "feature/HAL-1-vows")
    assert.same(fresh, prepare())
  end)

  it("never moves what Inde has not committed off a merged branch", function()
    local tip = vow("feature/HAL-1-vows")
    pulls({ { state = "MERGED", baseRefName = "staging", headRefOid = tip } })
    git(mine, "switch", "-q", "feature/HAL-1-vows")
    vim.fn.writefile({ "one more promise" }, mine .. "/promise.txt")
    assert.same({ branch = "feature/HAL-1-vows" }, prepare())
  end)

  it("goes back to a merged branch that has newer commits or an open PR", function()
    local tip = vow("feature/HAL-1-vows")
    local merged = { state = "MERGED", baseRefName = "staging", headRefOid = tip }
    pulls({ merged, { state = "OPEN", baseRefName = "main", headRefOid = tip } })
    assert.same({ branch = "feature/HAL-1-vows" }, prepare())
    pulls({ merged })
    git(mine, "commit", "-q", "--allow-empty", "-m", "Promise more")
    git(mine, "switch", "-q", "staging")
    assert.same({ branch = "feature/HAL-1-vows" }, prepare())
  end)

  it("knows a merge commit without GitHub", function()
    vow("feature/HAL-1-vows")
    git(mine, "push", "-q", "origin", "feature/HAL-1-vows")
    git(origin, "merge", "-q", "--no-ff", "-m", "Merge the vows", "feature/HAL-1-vows")
    assert.same({ "feature/HAL-1-vows" }, prepare().merged)
  end)

  it("takes the branch only origin has when Inde's own one is merged", function()
    local tip = vow("feature/HAL-1-vows")
    pulls({ { state = "MERGED", baseRefName = "staging", headRefOid = tip } })
    git(origin, "switch", "-qc", "bugfix/HAL-1-ring")
    git(origin, "commit", "-q", "--allow-empty", "-m", "Polish the ring")
    git(origin, "switch", "-q", "staging")
    assert.same({ branch = "bugfix/HAL-1-ring" }, prepare())
  end)

  it("brings the branch only origin has, never one of a longer key", function()
    git(origin, "branch", "feature/HAL-1-vows")
    git(origin, "branch", "feature/HAL-12-roses")
    assert.same({ branch = "feature/HAL-1-vows" }, prepare())
    assert.equal(
      "origin/feature/HAL-1-vows",
      git(mine, "rev-parse", "--abbrev-ref", "feature/HAL-1-vows@{upstream}")
    )
  end)

  it("asks Inde which one when there are several", function()
    git(mine, "branch", "feature/HAL-1-vows")
    git(mine, "branch", "bugfix/HAL-1-ring")
    local select, offered = vim.ui.select, nil
    rawset(vim.ui, "select", function(items, _, on_choice)
      offered = #items
      on_choice(items[1])
    end)
    local place = prepare()
    rawset(vim.ui, "select", function(_, _, on_choice)
      on_choice(nil)
    end)
    git(mine, "switch", "-q", "staging")
    local none, problem = prepare()
    rawset(vim.ui, "select", select)
    assert.equal(2, offered)
    assert.same({ branch = "bugfix/HAL-1-ring" }, place)
    assert.is_nil(none)
    assert.is_truthy(problem:find("several branches", 1, true))
  end)

  it("tells a build what it needs next", function()
    local function step()
      local found, answered
      clone.step(mine, "HAL-1", function(name)
        found, answered = name, true
      end)
      wait("the clone answers", function()
        return answered
      end)
      return found
    end
    assert.is_nil(step())
    git(mine, "switch", "-qc", "feature/HAL-1-vows")
    assert.is_nil(step())
    vim.fn.writefile({ "forever" }, mine .. "/vow.txt")
    assert.equal("commit", step())
    git(mine, "add", ".")
    git(mine, "commit", "-qm", "Add a vow")
    assert.equal("publish", step())
    -- what a commit never takes cannot hold the PR
    vim.fn.writefile({ "SECRET=roses" }, mine .. "/.env.local")
    vim.fn.mkdir(mine .. "/logs", "p")
    vim.fn.writefile({ "hunk" }, mine .. "/logs/hunk.log")
    assert.equal("publish", step())
    vim.fn.writefile({ "eternal" }, mine .. "/vow.txt")
    assert.equal("commit", step())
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

describe("the way from a build to its PR", function()
  local build = require("yggdrasil.quest.stages.implement")
  local names = { "yggdrasil.pr", "yggdrasil.repos" }
  local before, step, record, opened, asked

  before_each(function()
    before, step, opened = {}, "publish", 0
    talk.GOODBYE_MS = 1000
    record = { stage = "implement", dir = "/vows" }
    local fakes = {
      {
        open = function(opts)
          opened, asked = opened + 1, not (opts and opts.direct)
        end,
      },
      {
        root = function()
          return "/vows"
        end,
      },
    }
    for i, name in pairs(names) do
      before[name] = package.loaded[name] or false
      package.loaded[name] = fakes[i]
    end
    before.get, before.step = store.get, clone.step
    rawset(clone, "step", function(_, _, done)
      done(step)
    end)
    rawset(store, "get", function()
      return record
    end)
  end)
  after_each(function()
    rawset(store, "get", before.get)
    rawset(clone, "step", before.step)
    before.get, before.step = nil, nil
    for name, module in pairs(before) do
      package.loaded[name] = module or nil
    end
  end)

  it("opens the PR once Inde's commit is in", function()
    build.committed("/vows", "HAL-1")
    assert.equal(1, build.left())
    assert.equal(0, opened)
    wait("the PR", function()
      return opened == 1
    end)
    assert.is_false(asked)
    assert.is_nil(build.left())
  end)

  it("updates the PR with what Inde commits during its review", function()
    record.stage = "review"
    build.committed("/vows", "HAL-1")
    assert.equal(1, build.left())
    build.publish("HAL-1")
    vim.wait(1200)
    assert.equal(1, opened)
  end)

  it("waits for the next commit when Inde types during the countdown", function()
    build.committed("/vows", "HAL-1")
    assert.equal(1, build.left())
    vim.api.nvim_feedkeys("l", "tx", false)
    wait("the countdown stops", function()
      return build.left() == nil
    end)
    vim.wait(1200)
    assert.equal(0, opened)
  end)

  it("waits while changes are left, and never acts for another clone or step", function()
    step = "commit"
    build.committed("/vows", "HAL-1")
    step = "publish"
    build.committed("/letters", "HAL-1")
    record.stage = "qa"
    build.committed("/vows", "HAL-1")
    assert.is_nil(build.left())
    assert.equal(0, opened)
  end)
end)

describe("a quest from the analysis to QA", function()
  local quest = require("yggdrasil.quest")
  local path, bin, state, stubbed, ticket, pull, answered, taken
  local URL = "https://github.com/haligtree/vows/pull/7"

  local function stub(name, fields)
    stubbed[name] = package.loaded[name] or false
    package.loaded[name] = fields
  end

  before_each(function()
    path, bin, state, stubbed = vim.env.PATH, vim.fn.tempname(), vim.env.XDG_STATE_HOME, {}
    vim.env.XDG_STATE_HOME = vim.fn.tempname()
    package.loaded["yggdrasil.memory"] = nil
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
    answered, taken = false, nil
    stub("yggdrasil.quest.jira", {
      answered = function(_, _, done)
        done(answered)
      end,
      read = function(_, done)
        done(ticket, "inde")
      end,
      to_review = function(_, done)
        ticket.status = "Code Review"
        done("moved")
      end,
    })
    stub("yggdrasil.queue", {
      refresh = function() end,
      take = function(issue)
        taken = issue.key
      end,
    })
    stub("yggdrasil.jira", {
      refresh = function() end,
      list = function()
        return { { key = "HAL-1", status = "To-Do", category = "new" } }
      end,
    })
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
    require("yggdrasil.campaign.store").drain()
    package.loaded["yggdrasil.memory"] = nil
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

  it("asks who takes the ticket once Inde's answer is posted", function()
    require("yggdrasil.quest.answer").start("HAL-1", "9", vim.fn.getcwd())
    assert.same({}, quest.quests())
    stop("HAL-1")
    assert.is_nil(talk.get("HAL-1").leaving)
    answered = true
    stop("HAL-1")
    closed("HAL-1")
    assert.equal("HAL-1", taken)
  end)

  it("stays when Inde keeps talking after the goodbye", function()
    talk.GOODBYE_MS, answered = 50, true
    require("yggdrasil.quest.answer").start("HAL-1", "9", vim.fn.getcwd())
    stop("HAL-1")
    talk.on_event({ hook = "UserPromptSubmit", session = talk.get("HAL-1").session })
    stop("HAL-1")
    vim.wait(150)
    assert.is_not_nil(talk.get("HAL-1"))
    assert.is_nil(taken)
  end)

  it("names the step on the curtain, and one Claude answers two Enters", function()
    local signs, covered = {}, {}
    stub("yggdrasil.fog", {
      roll = function(name, opts)
        table.insert(signs, { name, opts.caption })
        table.insert(covered, opts.on_covered)
      end,
    })
    quest.analyze("HAL-1", true)
    quest.analyze("HAL-1", true)
    assert.is_nil(talk.get("HAL-1"))
    covered[1]()
    local session = talk.get("HAL-1").session
    covered[2]()
    assert.equal(session, talk.get("HAL-1").session)
    assert.equal("HAL-1 · Analyze for me", signs[1][1])
    assert.is_truthy(signs[1][2]:find("◉ Analyze", 1, true))
  end)

  describe("cut halfway", function()
    local remembers

    -- Claude keeps the conversation, and the editor that had it is gone
    before_each(function()
      remembers = talk.remembers
      rawset(talk, "remembers", function(session)
        return session ~= nil
      end)
    end)
    after_each(function()
      rawset(talk, "remembers", remembers)
    end)

    local function told()
      local path_of = bin .. "/claude.args"
      wait("Claude opens", function()
        return vim.fn.filereadable(path_of) == 1
      end)
      return table.concat(vim.fn.readfile(path_of), "\n")
    end

    local function cut(record)
      store.update("HAL-1", function()
        return vim.tbl_extend("force", { at = 0, origin = vim.fn.getcwd() }, record)
      end)
    end

    it("remembers an analysis from its first moment", function()
      quest.analyze("HAL-1", true)
      local record = assert(store.get("HAL-1"))
      local analysis = assert(record.analysis)
      assert.equal("analyze", record.stage)
      assert.is_true(analysis.mine)
      assert.equal(assert(talk.get("HAL-1")).session, analysis.session)
    end)

    it("goes on with the same analysis and never takes the restart for a yes", function()
      cut({
        stage = "analyze",
        analysis = { mine = true, session = "s-1", dir = vim.fn.getcwd() },
      })
      assert.is_true(quest.quests()["HAL-1"].stopped)
      quest.resume("HAL-1")
      local args = told()
      assert.is_truthy(args:find("--resume s-1", 1, true))
      assert.is_truthy(args:find("not a yes to anything", 1, true))
      assert.is_false(quest.quests()["HAL-1"].stopped)
    end)

    it("builds at once when Jira already has the ticket in Inde's hands", function()
      cut({ stage = "analyze", analysis = { mine = true, session = "s-1", dir = "/" } })
      ticket.status = "In Progress"
      local built
      local build = quest.build
      rawset(quest, "build", function(key)
        built = key
      end)
      quest.resume("HAL-1")
      wait("the build", function()
        return built == "HAL-1"
      end)
      rawset(quest, "build", build)
      assert.equal("implement", store.get("HAL-1").stage)
      assert.is_nil(store.get("HAL-1").analysis)
      assert.is_nil(talk.get("HAL-1"))
    end)

    it("lets go of one that Claire already has", function()
      cut({ stage = "analyze", analysis = { mine = false, session = "s-1", dir = "/" } })
      ticket = { status = "Refined", category = "indeterminate", assignee = "claire" }
      quest.resume("HAL-1")
      assert.is_nil(store.get("HAL-1"))
      assert.is_nil(talk.get("HAL-1"))
    end)

    local function vows()
      local dir = vim.fn.tempname()
      vim.fn.mkdir(dir, "p")
      git(dir, "init", "-q", "-b", "feature/HAL-1-vows")
      git(dir, "commit", "-q", "--allow-empty", "-m", "Start")
      return assert(vim.uv.fs_realpath(dir))
    end

    it("never builds in two windows at once, and goes on once the other one is gone", function()
      local other = vim.fn.jobstart({ vim.v.progpath, "--headless", "--clean" })
      local dir, place = vows(), vim.fn.getcwd()
      vim.fn.chdir(dir)
      cut({ stage = "implement", session = "s-2", dir = dir, pid = vim.fn.jobpid(other) })
      assert.is_true(quest.quests()["HAL-1"].elsewhere)
      quest.resume("HAL-1")
      vim.wait(300)
      assert.is_nil(talk.get("HAL-1"))
      vim.fn.jobstop(other)
      vim.fn.jobwait({ other }, 5000)
      quest.resume("HAL-1")
      told()
      assert.equal(vim.uv.os_getpid(), store.get("HAL-1").pid)
      require("yggdrasil.claude_panel.tab").finish("HAL-1")
      wait("the build lets go", function()
        return store.get("HAL-1").pid == nil
      end)
      vim.fn.chdir(place)
      vim.fn.delete(dir, "rf")
      assert.equal("implement", store.get("HAL-1").stage)
    end)

    it("lets go of a build whose clone is not ready", function()
      local dir, place = vows(), vim.fn.getcwd()
      git(dir, "switch", "-q", "--detach")
      vim.fn.chdir(dir)
      cut({ stage = "implement", session = "s-2", dir = dir })
      quest.resume("HAL-1")
      wait("the build is taken", function()
        return store.get("HAL-1").pid ~= nil
      end)
      wait("the build lets go", function()
        return store.get("HAL-1").pid == nil
      end)
      vim.fn.chdir(place)
      vim.fn.delete(dir, "rf")
      assert.is_nil(talk.get("HAL-1"))
    end)

    it("tells a build where its clone stands and to go on", function()
      local dir = vows()
      local place = vim.fn.getcwd()
      vim.fn.chdir(dir)
      cut({ stage = "implement", session = "s-2", dir = dir })
      quest.resume("HAL-1")
      local args = told()
      vim.fn.chdir(place)
      vim.fn.delete(dir, "rf")
      assert.is_truthy(args:find("--resume s-2", 1, true))
      assert.is_truthy(args:find("go on where you stopped", 1, true))
      assert.is_truthy(args:find("already on feature/HAL-1-vows", 1, true))
    end)

    it("takes back a hand off whose nvim died, whoever has its number now", function()
      local shell = vim.fn.jobstart({ "sleep", "30" })
      cut({
        stage = "qa",
        session = "s-3",
        asked = true,
        prs = { URL },
        pid = vim.fn.jobpid(shell),
      })
      assert.is_false(quest.quests()["HAL-1"].elsewhere)
      quest.resume("HAL-1")
      assert.is_truthy(told():find("notify_qa.sh is not running", 1, true))
      vim.fn.jobstop(shell)
    end)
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

  it("waits for Inde to build a ticket that was already In Progress", function()
    local built
    local build = quest.build
    rawset(quest, "build", function(key)
      built = key
    end)
    ticket.status = "In Progress"
    quest.analyze("HAL-1", true, { mine = true, status = "In Progress" })
    stop("HAL-1")
    vim.wait(200)
    assert.is_nil(built)
    assert.equal("analyze", store.get("HAL-1").stage)
    talk.get("HAL-1").go()
    wait("the build starts", function()
      return built == "HAL-1"
    end)
    rawset(quest, "build", build)
    assert.equal("implement", store.get("HAL-1").stage)
  end)

  it("never builds what Inde chose to delegate", function()
    ticket.status = "In Progress"
    quest.analyze("HAL-1", false, { mine = true, status = "In Progress" })
    stop("HAL-1")
    vim.wait(200)
    assert.equal("analyze", store.get("HAL-1").stage)
    assert.is_nil(talk.get("HAL-1").offer)
  end)

  it("hears Claude finish out of sight without any hook", function()
    local steps, pulse = require("yggdrasil.quest.actions"), require("yggdrasil.quest.pulse")
    local quiet, warm, check = steps.QUIET_MS, steps.WARM_UP_MS, pulse.CHECK_MS
    steps.QUIET_MS, steps.WARM_UP_MS, pulse.CHECK_MS = 400, 200, 25
    vim.fn.writefile({
      "#!/bin/sh",
      "for i in 1 2 3 4 5 6 7 8 9 10; do echo $i; sleep 0.1; done",
      "exec cat",
    }, bin .. "/claude")
    local turns, began, ended_at = 0, vim.uv.now(), nil
    talk.start({
      key = "HAL-1",
      stage = "qa",
      title = "Hand off",
      dir = vim.fn.getcwd(),
      quiet = true,
      on_turn = function()
        turns, ended_at = turns + 1, ended_at or vim.uv.now()
      end,
    })
    wait("the turn ends", function()
      return turns > 0
    end)
    vim.wait(300)
    steps.QUIET_MS, steps.WARM_UP_MS, pulse.CHECK_MS = quiet, warm, check
    assert.equal(1, turns)
    assert.is_true(ended_at - began >= 1000)
  end)

  it(
    "keeps the conversation when Inde types during the countdown, with the step on offer",
    function()
      talk.GOODBYE_MS, answered = 1500, true
      require("yggdrasil.quest.answer").start("HAL-1", "9", vim.fn.getcwd())
      stop("HAL-1")
      assert.equal(2, talk.get("HAL-1").offer.left)
      vim.api.nvim_feedkeys("l", "tx", false)
      vim.wait(100)
      assert.is_nil(talk.get("HAL-1").leaving)
      assert.same({ step = "choose what to do with the ticket" }, talk.get("HAL-1").offer)
      talk.get("HAL-1").go()
      closed("HAL-1")
      assert.equal("HAL-1", taken)
    end
  )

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

  it("keeps a build from a refined ticket until somebody sends it back", function()
    local listed = { key = "HAL-1", status = "Refined", category = "indeterminate" }
    stub("yggdrasil.jira", {
      list = function()
        return { listed }
      end,
      fetched = os.time,
    })
    quest.setup()
    store.update("HAL-1", function()
      return { stage = "implement", at = 0, began = "Refined" }
    end)
    local function hear(status)
      listed.status = status
      vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilJiraChanged" })
      return store.get("HAL-1")
    end
    assert.equal("Refined", hear("Refined").began)
    assert.is_nil(assert(hear("In Progress")).began)
    assert.is_nil(hear("Refined"))
  end)

  it("lets go of the build when its PR opens, so no window seems to hold the review", function()
    store.update("HAL-1", function()
      return { stage = "implement", at = 0, pid = vim.uv.os_getpid(), began = "Refined" }
    end)
    require("yggdrasil.quest.stages.review").enter("HAL-1", URL, "/vows")
    local record = assert(store.get("HAL-1"))
    assert.equal("review", record.stage)
    assert.is_nil(record.pid)
    assert.is_nil(record.began)
  end)

  it("goes back to building when the PR is closed without merging", function()
    store.update("HAL-1", function()
      return { stage = "review", at = 0, prs = { URL } }
    end)
    pull({ state = "CLOSED", baseRefName = "staging" })
    -- the test before asked GitHub a moment ago
    package.loaded["yggdrasil.quest.stages.review"] = nil
    quest.watch()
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
