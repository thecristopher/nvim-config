local git = require("yggdrasil.git")
local review = require("yggdrasil.review")

describe("deferred Git operations", function()
  local old, commands, root
  before_each(function()
    old = {
      system = vim.system,
      shell = vim.fn.system,
      repo = git.repo,
      progress = package.loaded["yggdrasil.progress"],
      franchise = package.loaded["yggdrasil.franchise"],
    }
    root = "/first"
    commands = {}
    rawset(git, "repo", function()
      return root
    end)
    package.loaded["yggdrasil.progress"] = {
      start = function()
        return {
          stream = require("yggdrasil.progress.actions.stream").new(),
          update = function() end,
        }
      end,
    }
    package.loaded["yggdrasil.franchise"] = {
      line = function(k)
        return k
      end,
    }
    rawset(vim.fn, "system", function(args)
      if args[4] == "config" then
        return "main"
      end
      return "topic"
    end)
    rawset(vim, "system", function(cmd, opts, cb)
      table.insert(commands, { cmd = cmd, cwd = opts.cwd, done = cb })
    end)
  end)
  after_each(function()
    git.repo = old.repo
    vim.system = old.system
    vim.fn.system = old.shell
    package.loaded["yggdrasil.progress"] = old.progress
    package.loaded["yggdrasil.franchise"] = old.franchise
  end)
  it("merges inside the original repository after switching buffers", function()
    git.sync()
    assert.equals("fetch", commands[1].cmd[4])
    assert.equals("--progress", commands[1].cmd[5])
    root = "/second"
    commands[1].done({ code = 0 })
    assert.is_true(vim.wait(500, function()
      return #commands == 2
    end))
    assert.same({ "git", "-C", "/first", "merge", "--no-edit", "origin/main" }, commands[2].cmd)
  end)
  it("uses the full URL for both view and diff", function()
    local url = "https://github.com/example/other/pull/42"
    review.review(url .. "/files")
    assert.equals(url, commands[1].cmd[4])
    root = "/second"
    commands[1].done({ code = 0, stdout = vim.json.encode({ number = 42, url = url }) })
    assert.is_true(vim.wait(500, function()
      return #commands == 2
    end))
    assert.equals(url, commands[2].cmd[4])
    assert.equals("/first", commands[2].cwd)
  end)
end)
