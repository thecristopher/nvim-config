local format = require("yggdrasil.format.actions")

describe("the style a formatter gets", function()
  local root

  before_each(function()
    root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/lua", "p")
  end)

  after_each(function()
    vim.fn.delete(root, "rf")
  end)

  it("is ours where Claire's project says nothing", function()
    assert.same(
      { "--indent-type", "Spaces", "--indent-width", "2" },
      format.stylua_args(root .. "/lua")
    )
    assert.same({ "-i", "2", "-ci" }, format.shfmt_args(root))
  end)

  it("is Malenia's when she configured stylua", function()
    vim.fn.writefile({ 'indent_type = "Tabs"' }, root .. "/stylua.toml")
    assert.same({}, format.stylua_args(root .. "/lua"))
  end)

  it("follows an editorconfig in both", function()
    vim.fn.writefile({ "root = true" }, root .. "/.editorconfig")
    assert.same({}, format.stylua_args(root))
    assert.same({}, format.shfmt_args(root))
  end)
end)
