-- The editing keys typed for real, over the text they change
local actions = require("yggdrasil.editing.actions")

describe("throw_away", function()
  it("keeps the clipboard when Claire names no register", function()
    assert.equal('"_c', actions.throw_away("c", "+", "unnamedplus"))
    assert.equal('"_x', actions.throw_away("x", "*", "unnamed"))
    assert.equal('"_X', actions.throw_away("X", '"', ""))
  end)

  it("leaves the text to the register Malenia named", function()
    assert.equal("C", actions.throw_away("C", "a", "unnamedplus"))
  end)
end)

describe("typed keys", function()
  local buf

  local function type_keys(keys)
    vim.api.nvim_feedkeys(vim.keycode(keys), "xt", false)
  end

  local function line()
    return vim.api.nvim_get_current_line()
  end

  before_each(function()
    vim.o.clipboard = ""
    package.loaded["yggdrasil.keymaps"] = nil
    require("yggdrasil.keymaps")
    buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(buf)
    vim.fn.setreg('"', "playlist")
    vim.fn.setreg("a", "")
  end)

  after_each(function()
    type_keys("<Esc>")
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  it("sends the word Inde changes to the register named for it", function()
    vim.api.nvim_set_current_line("roses for Malenia")
    type_keys('0"aciwtulips<Esc>')
    assert.equal("tulips for Malenia", line())
    assert.equal("roses", vim.fn.getreg("a"))
  end)

  it("keeps what Claire copied when she deletes three letters", function()
    vim.api.nvim_set_current_line("xxxClaire")
    type_keys("03x")
    assert.equal("Claire", line())
    assert.equal("playlist", vim.fn.getreg('"'))
  end)

  it("lowers the number Malenia selected with <C-x>", function()
    vim.api.nvim_set_current_line("date 7")
    type_keys("$v<C-x>")
    assert.equal("date 6", line())
  end)

  it("moves the end of a selection left with <C-h>", function()
    vim.api.nvim_set_current_line("abcdef")
    type_keys("0vll<C-h>d")
    assert.equal("cdef", line())
  end)

  it("leaves Visual with <C-c> and copies nothing", function()
    vim.api.nvim_set_current_line("Anniversary")
    type_keys("0vl<C-c>")
    assert.equal("n", vim.fn.mode())
    assert.equal("playlist", vim.fn.getreg('"'))
  end)

  it("erases with <BS> what Leon selected", function()
    vim.api.nvim_set_current_line("abcdef")
    type_keys("0vl<BS>")
    assert.equal("cdef", line())
  end)
end)

describe("node selection", function()
  local buf

  before_each(function()
    local grow = vim.fn.maparg("an", "x", false, true).callback
    local shrink = vim.fn.maparg("in", "x", false, true).callback
    require("yggdrasil.editing").select_nodes(grow, shrink)
    buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(buf)
    vim.api.nvim_set_current_line("local date = dinner(claire, inde)")
    vim.treesitter.start(buf, "lua")
    vim.api.nvim_win_set_cursor(0, { 1, 20 })
  end)

  after_each(function()
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  local function selected(keys)
    vim.api.nvim_feedkeys(vim.keycode(keys .. '"ny'), "xt", false)
    return vim.fn.getreg("n")
  end

  it("grows from the name to its arguments", function()
    assert.equal("claire", selected("<C-Space>"))
    assert.equal("(claire, inde)", selected("<C-Space><C-Space>"))
  end)

  it("shrinks back to the name", function()
    assert.equal("claire", selected("<C-Space><C-Space><BS>"))
  end)

  it("still erases a selection Claire made by hand after one", function()
    selected("<C-Space>")
    vim.api.nvim_feedkeys(vim.keycode("0vllll<BS>"), "xt", false)
    assert.equal(" date = dinner(claire, inde)", vim.api.nvim_get_current_line())
  end)
end)
