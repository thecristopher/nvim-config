-- the file on screen after git rewrote it, in a real repo
describe("a git command that rewrites files", function()
  local git = require("yggdrasil.git")
  local root, repo, notify, told

  local function run(...)
    local command =
      { "git", "-C", root, "-c", "user.name=Inde", "-c", "user.email=inde@graceful.love" }
    local result = vim.system(vim.list_extend(command, { ... })):wait()
    assert.equal(0, result.code, result.stderr)
  end

  local function letter()
    return vim.api.nvim_buf_get_lines(0, 0, -1, false)
  end

  before_each(function()
    root, told = vim.fn.tempname(), 0
    vim.system({ "git", "init", "-q", "-b", "main", root }):wait()
    root = assert(vim.uv.fs_realpath(root))
    run("config", "user.name", "Inde")
    run("config", "user.email", "inde.navarrete@graceful.love")
    vim.fn.writefile({ "Dear Claire" }, root .. "/letter.txt")
    run("add", ".")
    run("commit", "-q", "-m", "First letter")
    repo, notify = git.repo, vim.notify
    rawset(git, "repo", function()
      return root
    end)
    vim.notify = function()
      told = told + 1
    end
    vim.o.autoread = true
    vim.fn.writefile({ "Dear Claire, my love" }, root .. "/letter.txt")
    vim.cmd.edit(vim.fn.fnameescape(root .. "/letter.txt"))
  end)

  after_each(function()
    vim.cmd("bwipeout!")
    rawset(git, "repo", repo)
    vim.notify = notify
    vim.fn.delete(root, "rf")
  end)

  local function finished()
    assert.is_true(vim.wait(5000, function()
      return told > 0
    end, 5))
  end

  it("shows the letter as it was once Inde stashes her words", function()
    git.stash()
    finished()
    assert.same({ "Dear Claire" }, letter())
  end)

  it("shows the conflict a failed pop left", function()
    run("stash")
    vim.fn.writefile({ "Dear Malenia" }, root .. "/letter.txt")
    run("commit", "-q", "-am", "Second letter")
    vim.cmd("silent edit!")
    git.stash_pop()
    finished()
    assert.is_truthy(table.concat(letter(), "\n"):find("<<<<<<<", 1, true))
  end)
end)
