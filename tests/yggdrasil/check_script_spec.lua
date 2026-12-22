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
end)
