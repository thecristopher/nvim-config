-- the CI of a branch, with git and gh answered by the test
describe("the CI run in the statusline", function()
  local ci, kept, gh, tips, asked

  local function runs(state)
    return vim.json.encode({
      {
        status = "completed",
        conclusion = state,
        workflowName = "Vows",
        url = "",
        headSha = "pushed",
        databaseId = 7,
        workflowDatabaseId = 1,
        event = "push",
      },
    })
  end

  before_each(function()
    kept = {
      system = vim.system,
      executable = vim.fn.executable,
      repos = package.loaded["yggdrasil.repos"] or false,
    }
    tips = { HEAD = "local", ["refs/remotes/origin/feature/vows"] = "pushed" }
    gh, asked = { code = 0, stdout = runs("failure") }, {}
    package.loaded["yggdrasil.repos"] = {
      root = function()
        return "/haligtree"
      end,
      branch = function()
        return "feature/vows"
      end,
    }
    rawset(vim.fn, "executable", function()
      return 1
    end)
    rawset(vim, "system", function(cmd, _, done)
      if cmd[1] == "gh" then
        table.insert(asked, cmd[vim.fn.index(cmd, "--commit") + 2])
        return done(gh)
      end
      local sha = tips[cmd[#cmd]]
      done({ code = sha and 0 or 1, stdout = sha or "" })
    end)
    package.loaded["yggdrasil.ci"] = nil
    ci = require("yggdrasil.ci")
  end)

  after_each(function()
    rawset(vim, "system", kept.system)
    rawset(vim.fn, "executable", kept.executable)
    package.loaded["yggdrasil.repos"] = kept.repos or nil
    package.loaded["yggdrasil.ci"] = nil
  end)

  local function check(times)
    ci.check()
    assert.is_true(vim.wait(1000, function()
      return #asked == times
    end))
    vim.wait(50)
  end

  it("is the pushed commit's while Claire has one more at home", function()
    check(1)
    assert.same({ "pushed" }, asked)
    assert.equal("failed", assert(ci.latest()).state)
  end)

  it("stays when gh fails", function()
    check(1)
    gh = { code = 1, stdout = "" }
    check(2)
    assert.equal("failed", assert(ci.latest()).state)
  end)

  it("asks nothing about a branch Inde never pushed", function()
    tips["refs/remotes/origin/feature/vows"] = nil
    ci.check()
    vim.wait(100)
    assert.same({}, asked)
    assert.is_nil(ci.latest())
  end)
end)
