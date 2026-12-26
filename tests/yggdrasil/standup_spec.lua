describe("the standup", function()
  local root, path, uis, standup, before, home

  local function sh(text, name)
    vim.fn.writefile({ "#!/bin/sh", text }, root .. "/bin/" .. name)
    vim.uv.fs_chmod(root .. "/bin/" .. name, 493)
  end

  local function git(...)
    local result = vim.system({ "git", "-C", root .. "/vows", ... }, { text = true }):wait()
    assert.equal(0, result.code, result.stderr)
  end

  before_each(function()
    root, path, uis, home = vim.fn.tempname(), vim.env.PATH, vim.api.nvim_list_uis, vim.env.HOME
    vim.fn.mkdir(root .. "/bin", "p")
    vim.fn.mkdir(root .. "/vows", "p")
    vim.env.HOME, vim.env.PATH = root, root .. "/bin:" .. path
    vim.fn.writefile(
      { "[user]", "name = Inde", "email = inde@graceful.love" },
      root .. "/.gitconfig"
    )
    sh("echo []", "gh")
    before = package.loaded["yggdrasil.repos"] or false
    package.loaded["yggdrasil.repos"] = {
      list = function()
        return { root .. "/vows" }
      end,
    }
    package.loaded["yggdrasil.standup"] = nil
    standup = require("yggdrasil.standup")
    git("init", "-q")
    vim.fn.writefile({ "roses" }, root .. "/vows/letter.txt")
    git("add", ".")
    git("commit", "-qm", "Start the letter")
  end)
  after_each(function()
    vim.env.PATH, vim.env.HOME = path, home
    rawset(vim.api, "nvim_list_uis", uis)
    package.loaded["yggdrasil.repos"] = before or nil
    package.loaded["yggdrasil.standup"] = nil
    vim.fn.delete(root, "rf")
  end)

  local function collect()
    local report
    standup.collect(function(found)
      report = found
    end)
    assert.is_true(vim.wait(8000, function()
      return report ~= nil
    end, 10))
    return report
  end

  it("leaves out what Inde only stashed", function()
    vim.fn.writefile({ "gold" }, root .. "/vows/letter.txt")
    git("stash", "-q")
    local commits = collect().by_repo.vows
    assert.equal(1, #commits)
    assert.equal("Start the letter", commits[1].subject)
  end)

  it("says when GitHub did not answer", function()
    assert.is_false(collect().unread)
    sh("exit 1", "gh")
    assert.is_true(collect().unread)
  end)

  it("is gathered once the HUD asks for it", function()
    rawset(vim.api, "nvim_list_uis", function()
      return { {} }
    end)
    standup.WARM_MS = 0
    assert.is_nil(standup.hub_item())
    assert.is_true(vim.wait(8000, function()
      return standup.hub_item() ~= nil
    end, 10))
    assert.equal(1, standup.hub_item().count)
  end)
end)
