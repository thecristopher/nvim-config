-- The splits after the terminal itself changes size
local actions = require("yggdrasil.resize.actions")

local function split(width, height, fixed)
  return { width = width, height = height, fixed_width = fixed == true, fixed_height = false }
end

describe("scaled", function()
  it("keeps the share Claire gave each split", function()
    local layout = { columns = 100, lines = 40, wins = { split(74, 38), split(25, 38) } }
    local wins = actions.scaled(layout, 200, 40).wins
    assert.equal(149, wins[1].width)
    assert.equal(51, wins[2].width)
    assert.equal(38, wins[1].height)
  end)

  it("leaves the tree Malenia pinned at its width", function()
    local layout = { columns = 100, lines = 40, wins = { split(30, 38, true) } }
    assert.equal(30, actions.scaled(layout, 200, 40).wins[1].width)
  end)

  it("never squeezes a split to nothing", function()
    local layout = { columns = 200, lines = 40, wins = { split(3, 1) } }
    local split_now = actions.scaled(layout, 40, 10).wins[1]
    assert.equal(1, split_now.width)
    assert.equal(1, split_now.height)
  end)
end)

describe("a terminal resize", function()
  local columns = vim.o.columns

  before_each(function()
    vim.o.equalalways = false
    vim.o.columns = 101
    require("yggdrasil.resize").setup()
    vim.cmd("only! | vsplit")
    require("yggdrasil.utils").set_width(vim.fn.win_getid(1), 75)
    -- the layout is remembered on the next tick after a split opens
    vim.wait(20)
    vim.api.nvim_exec_autocmds("WinResized", {})
  end)

  after_each(function()
    vim.cmd("only!")
    vim.o.columns = columns
  end)

  it("keeps Inde's wide split wide", function()
    vim.o.columns = 201
    vim.api.nvim_exec_autocmds("VimResized", {})
    vim.wait(actions.SETTLE_MS + 100)
    assert.is_true(math.abs(vim.api.nvim_win_get_width(vim.fn.win_getid(1)) - 150) <= 1)
  end)

  it("lets a pinned height grow when nothing sits under it", function()
    local lines = vim.o.lines
    local win = vim.fn.win_getid(1)
    vim.wo[win].winfixheight = true
    vim.api.nvim_exec_autocmds("WinResized", {})
    local height = vim.api.nvim_win_get_height(win)
    vim.o.lines = lines + 20
    vim.api.nvim_exec_autocmds("VimResized", {})
    vim.wait(actions.SETTLE_MS + 100)
    assert.equal(height + 20, vim.api.nvim_win_get_height(win))
    vim.o.lines = lines
  end)

  it("gives the animations back once the layout settled", function()
    vim.api.nvim_exec_autocmds("VimResized", {})
    assert.is_true(vim.g.minianimate_disable)
    vim.wait(actions.SETTLE_MS + 150)
    assert.is_false(vim.g.minianimate_disable)
  end)

  it("still evens the splits when she resets the layout", function()
    vim.cmd("ResizeReset")
    assert.is_true(math.abs(vim.api.nvim_win_get_width(vim.fn.win_getid(1)) - 50) <= 1)
  end)
end)
