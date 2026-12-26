-- a PR draft sent from a real repo, with gh answered by the test
describe("sending a PR", function()
  local api = vim.api
  local root, kept, notices, published, prompt, gh_calls

  local STUBS = {
    "snacks",
    "yggdrasil.cinema.sendoff",
    "yggdrasil.cinema.route",
    "yggdrasil.branch_fight",
    "yggdrasil.voice",
    "yggdrasil.campaign",
    "yggdrasil.git.provider",
    "yggdrasil.progress",
    "yggdrasil.threads",
    "yggdrasil.pr",
  }

  local function git(...)
    local result = vim.system({ "git", "-C", root, ... }, { text = true }):wait()
    assert.equal(0, result.code, result.stderr)
    return vim.trim(result.stdout)
  end

  local function commit(name, lines)
    vim.fn.writefile(lines, root .. "/" .. name)
    git("add", ".")
    git("commit", "-q", "-m", "Write " .. name)
  end

  local function task()
    local function tell(_, text)
      table.insert(notices, text or "")
    end
    return {
      stream = require("yggdrasil.progress.actions.stream").new(),
      update = function() end,
      done = tell,
      fail = tell,
    }
  end

  local function stub_modules()
    package.loaded["snacks"] = {}
    package.loaded["yggdrasil.cinema.sendoff"] = {
      warm = function() end,
      premiere = function(_, opts)
        opts.on_covered()
      end,
    }
    package.loaded["yggdrasil.cinema.route"] = { show = function() end, stop = function() end }
    package.loaded["yggdrasil.branch_fight"] = { foe = function() end }
    package.loaded["yggdrasil.voice"] = { say = function() end }
    package.loaded["yggdrasil.threads"] = { refresh = function() end }
    package.loaded["yggdrasil.campaign"] = {
      capture = function() end,
      git_event = function() end,
      draft = function(_, _, done)
        done("", "")
      end,
    }
    package.loaded["yggdrasil.git.provider"] = {
      choose = function(_, _, done)
        done(true)
      end,
      run = function(_, text, done)
        prompt = text
        done({ code = 0, stdout = "TITLE: [feature/vows] Add the vows\n===\nFor Inde." })
      end,
    }
    package.loaded["yggdrasil.progress"] = { start = task }
  end

  before_each(function()
    root, notices, published, prompt, gh_calls, kept = vim.fn.tempname(), {}, nil, nil, {}, {}
    vim.system({ "git", "init", "-q", "-b", "main", root }):wait()
    root = assert(vim.uv.fs_realpath(root))
    git("config", "user.name", "Claire Redfield")
    git("config", "user.email", "claire.redfield@terrasave.org")
    commit("letter.txt", { "Dear Inde" })
    git("update-ref", "refs/remotes/origin/main", "HEAD")
    git("switch", "-q", "-c", "feature/vows")
    commit("a.txt", vim.split(("love\n"):rep(8000), "\n"))
    commit("vows.txt", { "I do" })
    git("update-ref", "refs/remotes/origin/feature/vows", "HEAD")
    for _, name in ipairs(STUBS) do
      kept[name] = package.loaded[name] or false
      package.loaded[name] = nil
    end
    stub_modules()
    kept.repo, kept.system, kept.executable =
      require("yggdrasil.git").repo, vim.system, vim.fn.executable
    kept.notify = vim.notify
    vim.notify = function(text)
      table.insert(notices, text)
    end
    rawset(require("yggdrasil.git"), "repo", function()
      return root
    end)
    rawset(vim.fn, "executable", function()
      return 1
    end)
    rawset(vim, "system", function(cmd, opts, done)
      if cmd[1] ~= "gh" then
        return kept.system(cmd, opts, done)
      end
      table.insert(gh_calls, cmd[3])
      done({ code = 0, stdout = cmd[3] == "list" and "[]" or "https://github.com/a/b/pull/7" })
    end)
    api.nvim_create_autocmd("User", {
      pattern = "YggdrasilPublished",
      once = true,
      callback = function(ev)
        published = ev.data
      end,
    })
    require("yggdrasil.pr").open({ direct = true })
    assert.is_true(vim.wait(8000, function()
      return api.nvim_buf_get_name(0):match("^draft://") ~= nil
    end, 5))
  end)

  after_each(function()
    rawset(vim, "system", kept.system)
    rawset(vim.fn, "executable", kept.executable)
    vim.notify = kept.notify
    rawset(require("yggdrasil.git"), "repo", kept.repo)
    for _, name in ipairs(STUBS) do
      package.loaded[name] = kept[name] or nil
    end
    vim.cmd("silent! %bwipeout!")
    vim.fn.delete(root, "rf")
  end)

  it("goes out though somebody merged into its base meanwhile", function()
    local head = git("rev-parse", "HEAD")
    git(
      "update-ref",
      "refs/remotes/origin/main",
      git("commit-tree", "-m", "Malenia", "HEAD^{tree}")
    )
    vim.fn.maparg("<C-s>", "n", false, true).callback()
    assert.is_true(vim.wait(8000, function()
      return published ~= nil
    end, 5))
    assert.same({ "list", "create" }, gh_calls)
    assert.same({
      root = root,
      branch = "feature/vows",
      head = head,
      url = "https://github.com/a/b/pull/7",
    }, published)
  end)

  it("stays home when its own branch moved", function()
    commit("ring.txt", { "silver" })
    notices = {}
    vim.fn.maparg("<C-s>", "n", false, true).callback()
    assert.is_true(vim.wait(8000, function()
      return #notices > 0
    end, 5))
    assert.is_truthy(notices[1]:find("Branch changed", 1, true))
    assert.same({ "list" }, gh_calls)
  end)

  it("previews a name with accents as Inde wrote it", function()
    commit("canción.txt", { "la nuestra" })
    local shown = git(unpack(require("yggdrasil.pr.actions").preview_args("main...feature/vows")))
    assert.is_truthy(shown:find("b/canción.txt", 1, true))
  end)

  it("tells the provider about a small file beside a huge one", function()
    assert.is_truthy(assert(prompt):find("+I do", 1, true))
    assert.is_truthy(prompt:find("more lines of this file left out", 1, true))
  end)
end)
