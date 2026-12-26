-- messages on a real file whose length changes between branches
describe("messages past the end of a file", function()
  local messages = require("yggdrasil.messages")
  local store = vim.fn.stdpath("state") .. "/yggdrasil_messages.json"
  local root

  before_each(function()
    root = vim.fn.tempname()
    vim.fn.mkdir(root .. "/.git", "p")
    root = vim.fs.normalize(assert(vim.uv.fs_realpath(root)))
    vim.fn.writefile({ "Dear Inde", "I", "miss", "you" }, root .. "/letter.txt")
    local left = {
      { line = 2, text = "Sweetheart ahead" },
      { line = 9, text = "Kiss required" },
    }
    vim.fn.writefile({ vim.json.encode({ [root] = { ["letter.txt"] = left } }) }, store)
    messages.setup()
    vim.cmd.edit(vim.fn.fnameescape(root .. "/letter.txt"))
  end)

  after_each(function()
    vim.cmd("bwipeout!")
    vim.api.nvim_del_augroup_by_name("yggdrasil_messages")
    vim.fn.delete(root, "rf")
    vim.fn.delete(store)
  end)

  it("are kept when Claire saves the shorter file", function()
    vim.api.nvim_buf_set_lines(0, 0, 0, false, { "My love," })
    vim.cmd("silent write")
    local stored = vim.json.decode(table.concat(vim.fn.readfile(store), "\n"))
    assert.same({
      { line = 3, text = "Sweetheart ahead" },
      { line = 9, text = "Kiss required" },
    }, stored[root]["letter.txt"])
  end)
end)
