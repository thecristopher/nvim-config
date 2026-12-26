-- Reopening a file lands where it was left, a commit message always starts at the top
describe("reopening", function()
  local dir

  before_each(function()
    dir = vim.fn.tempname()
    vim.fn.mkdir(dir, "p")
    -- at startup these autocmds are registered before nvim's own detection, so they see no filetype
    vim.cmd("filetype off")
    require("yggdrasil.autocmds")
  end)

  after_each(function()
    vim.cmd("filetype on")
  end)

  local function reopened_line(name)
    local path = dir .. "/" .. name
    vim.fn.writefile({ "Dear Malenia", "", "dinner at eight", "Claire" }, path)
    vim.cmd.edit(path)
    vim.api.nvim_win_set_cursor(0, { 3, 4 })
    vim.cmd("enew | bunload #")
    vim.cmd.edit(path)
    local line = vim.api.nvim_win_get_cursor(0)[1]
    vim.cmd("bwipeout!")
    return line
  end

  it("goes back to the line Claire was writing", function()
    assert.equal(3, reopened_line("letter.txt"))
  end)

  it("starts a commit message at the top", function()
    assert.equal(1, reopened_line("COMMIT_EDITMSG"))
  end)
end)
