describe("a project task", function()
  it("runs as long as Claire's dev server needs", function()
    local tasks = require("yggdrasil.tasks")
    local system, options = vim.system, {}
    rawset(vim, "system", function(_, opts)
      options = opts
      return { kill = function() end }
    end)
    local ok, err = pcall(tasks.run, "/vows", "dev", { "npm", "run", "dev" })
    rawset(vim, "system", system)
    assert(ok, err)
    assert.equal("/vows", options.cwd)
    assert.is_nil(options.timeout)
  end)
end)
