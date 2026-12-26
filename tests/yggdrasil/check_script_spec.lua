local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h")

local function read(path)
  return table.concat(vim.fn.readfile(root .. "/" .. path), "\n")
end

describe("the pre-commit checks", function()
  it("run everything CI runs, so nothing reaches Claire's PR broken", function()
    local ci, check = read(".github/workflows/ci.yml"), read("scripts/check.sh")
    for _, command in ipairs({
      "--check lua tests init.lua",
      "lua tests init.lua",
      "./scripts/luals.sh",
      "python3 -B -m unittest discover -s tests -p 'test_*.py'",
      "./scripts/check-core.sh",
      "./scripts/test.sh",
    }) do
      assert.is_truthy(ci:find(command, 1, true), command)
      assert.is_truthy(check:find(command, 1, true), command)
    end
  end)

  it("can be run by git", function()
    for _, path in ipairs({ ".githooks/pre-commit", "scripts/check.sh" }) do
      assert.equal(1, vim.fn.executable(root .. "/" .. path), path)
    end
  end)

  it("never sign what the specs commit with Claire's name", function()
    local repo = vim.fn.tempname()
    vim.fn.mkdir(repo .. "/scripts", "p")
    local check = repo .. "/scripts/check.sh"
    vim.fn.writefile({ "#!/bin/sh", 'echo "author:$GIT_AUTHOR_NAME$GIT_AUTHOR_EMAIL"' }, check)
    vim.uv.fs_chmod(check, 493)

    local function git(...)
      local command = { "git", "-C", repo, "-c", "core.hooksPath=" .. root .. "/.githooks" }
      vim.list_extend(
        command,
        { "-c", "user.name=Claire", "-c", "user.email=claire@terrasave.org" }
      )
      local result = vim.system(vim.list_extend(command, { ... }), { text = true }):wait()
      assert.equal(0, result.code, result.stderr)
      return result.stdout .. result.stderr
    end

    git("init", "-q")
    git("add", ".")
    local output = git("commit", "-m", "Leave Inde a note")
    vim.fn.delete(repo, "rf")
    assert.is_truthy(output:find("author:\n", 1, true), output)
  end)
end)
