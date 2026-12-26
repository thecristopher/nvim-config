-- the last commit of a real repo with a remote, only the question is answered by the test
describe("undoing the last commit", function()
  local git = require("yggdrasil.git")
  local root, remote, repo, confirm, notify, asked

  local function run(...)
    local command = { "git", "-C", root, "-c", "user.name=Claire" }
    vim.list_extend(command, { "-c", "user.email=claire.redfield@terrasave.org", ... })
    local result = vim.system(command):wait()
    assert.equal(0, result.code, result.stderr)
  end

  before_each(function()
    root, remote, asked = vim.fn.tempname(), vim.fn.tempname(), 0
    vim.system({ "git", "init", "-q", "--bare", remote }):wait()
    vim.system({ "git", "init", "-q", "-b", "main", root }):wait()
    run("commit", "-q", "--allow-empty", "-m", "Malenia's first letter")
    run("commit", "-q", "--allow-empty", "-m", "Malenia's second letter")
    run("remote", "add", "origin", remote)
    run("push", "-q", "origin", "main")
    run("switch", "-q", "-c", "feature/claire-answers")
    repo, confirm, notify = git.repo, vim.fn.confirm, vim.notify
    rawset(git, "repo", function()
      return root
    end)
    rawset(vim.fn, "confirm", function()
      asked = asked + 1
      return 2
    end)
    vim.notify = function() end
  end)

  after_each(function()
    rawset(git, "repo", repo)
    rawset(vim.fn, "confirm", confirm)
    vim.notify = notify
    vim.fn.delete(root, "rf")
    vim.fn.delete(remote, "rf")
  end)

  it("never offers Malenia's pushed commit on a branch without upstream", function()
    git.undo_commit()
    assert.equal(0, asked)
  end)

  it("offers Claire's own commit", function()
    run("commit", "-q", "--allow-empty", "-m", "Claire's answer")
    git.undo_commit()
    assert.equal(1, asked)
  end)
end)
