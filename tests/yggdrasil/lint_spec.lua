-- What a lint run hands to nvim-lint, from a save or from its key
---@diagnostic disable-next-line: different-requires
local lint = require("yggdrasil.lint")

describe("run", function()
  local ran

  before_each(function()
    ran = nil
    package.loaded.lint = {
      linters = { here = { cmd = vim.v.progpath }, missing = { cmd = "umbrella-lint" } },
      linters_by_ft = { letter = { "here", "missing" } },
      try_lint = function(names)
        ran = names
      end,
    }
    vim.cmd("enew!")
    vim.bo.filetype = "letter"
  end)

  after_each(function()
    package.loaded.lint = nil
    vim.cmd("bwipeout!")
  end)

  it("skips the linter Claire never installed", function()
    lint.run()
    assert.same({ "here" }, ran)
  end)

  it("leaves a buffer nobody can edit alone", function()
    vim.bo.modifiable = false
    lint.run()
    assert.is_nil(ran)
  end)
end)

describe("linters", function()
  it("leaves shell files to the language server, which runs shellcheck itself", function()
    package.loaded.lint = {}
    for _, spec in ipairs(require("plugins.tools")) do
      if spec[1] == "mfussenegger/nvim-lint" then
        spec.config()
      end
    end
    assert.is_nil(package.loaded.lint.linters_by_ft.sh)
    package.loaded.lint = nil
    vim.api.nvim_del_augroup_by_name("lint")
  end)
end)
