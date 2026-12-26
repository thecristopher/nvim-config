-- the review threads of two branches of one repo, with gh answered by the test
describe("review threads per branch", function()
  local ROOT = "/haligtree"
  local system, executable
  local threads, kept, branch, pulls, said, views

  local function answer(id)
    local node = {
      id = id,
      isResolved = false,
      path = "vows.txt",
      line = 1,
      comments = { nodes = { { author = { login = "malenia" }, body = "Say it again" } } },
    }
    local pull = { reviewThreads = { nodes = { node } } }
    return vim.json.encode({ data = { repository = { pullRequest = pull } } })
  end

  before_each(function()
    system, executable, kept = vim.system, vim.fn.executable, {}
    for _, name in ipairs({ "yggdrasil.repos", "yggdrasil.voice", "yggdrasil.threads" }) do
      kept[name] = package.loaded[name] or false
      package.loaded[name] = nil
    end
    branch, said, views = "feature/vows", 0, 0
    pulls = { ["feature/vows"] = "1", ["feature/ring"] = "2" }
    package.loaded["yggdrasil.repos"] = {
      root = function()
        return ROOT
      end,
      branch = function()
        return branch
      end,
    }
    package.loaded["yggdrasil.voice"] = {
      say = function()
        said = said + 1
      end,
    }
    rawset(vim.fn, "executable", function()
      return 1
    end)
    rawset(vim, "system", function(cmd, _, done)
      if cmd[2] == "pr" then
        views = views + 1
        local number = pulls[branch]
        local lost = { code = 1, stderr = "error connecting to api.github.com" }
        return done(number and { code = 0, stdout = number } or lost)
      end
      if cmd[2] == "repo" then
        return done({ code = 0, stdout = "claire/vows" })
      end
      done({ code = 0, stdout = answer(cmd[#cmd]) })
    end)
    threads = require("yggdrasil.threads")
  end)

  after_each(function()
    rawset(vim, "system", system)
    rawset(vim.fn, "executable", executable)
    for _, name in ipairs({ "yggdrasil.repos", "yggdrasil.voice", "yggdrasil.threads" }) do
      package.loaded[name] = kept[name] or nil
    end
  end)

  local function fetch()
    local done, result = false, {}
    threads.fetch(ROOT, function(...)
      result, done = { ... }, true
    end)
    assert.is_true(vim.wait(1000, function()
      return done
    end))
    return result
  end

  it("leaves the last branch's threads behind and asks for the new one's", function()
    fetch()
    assert.equal("number=1", assert(threads.open_threads(ROOT))[1].id)
    branch = "feature/ring"
    threads.look(ROOT)
    assert.is_nil(threads.open_threads(ROOT))
    assert.is_true(vim.wait(1000, function()
      return threads.open_threads(ROOT) ~= nil
    end))
    assert.equal("number=2", assert(threads.open_threads(ROOT))[1].id)
  end)

  it("never tells another branch's threads as news", function()
    fetch()
    branch = "feature/ring"
    fetch()
    assert.equal(0, said)
  end)

  it("keeps what it knew when the connection is lost", function()
    fetch()
    pulls = {}
    local result = fetch()
    assert.equal("error connecting to api.github.com", result[2])
    assert.is_nil(result[3])
    assert.equal(1, threads.count(ROOT))
  end)
end)
