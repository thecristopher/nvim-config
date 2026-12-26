describe("the colors every scene shares", function()
  local cells, buf, ns

  before_each(function()
    package.loaded["yggdrasil.ui.cells"] = nil
    cells = require("yggdrasil.ui.cells")
    buf = vim.api.nvim_create_buf(false, true)
    ns = vim.api.nvim_create_namespace("yggdrasil_cells_spec")
  end)

  after_each(function()
    vim.api.nvim_buf_delete(buf, { force = true })
    package.loaded["yggdrasil.ui.cells"] = nil
  end)

  local function draw(painter, first, count)
    local row = {}
    for index = 1, count do
      row[index] = { "x", first + index, 0 }
    end
    cells.begin(painter)
    cells.row(painter, buf, ns, 1, row)
  end

  local function names(owner)
    return #vim.fn.getcompletion("YggTree" .. owner, "highlight")
  end

  it("stop at one budget however many scenes Claire opens", function()
    cells.BUDGET, cells.RESERVE = 40, 5
    draw(cells.painter("Tree"), 0, 30)
    draw(cells.painter("Letters"), 0, 30)
    draw(cells.painter("Roses"), 0, 30)
    assert.equal(30, names("Tree"))
    assert.equal(10, names("Letters"))
    assert.equal(5, names("Roses"))
  end)

  it("borrow the nearest one once the budget is gone", function()
    cells.BUDGET, cells.RESERVE = 2, 0
    local painter = cells.painter("Borrowed")
    cells.begin(painter)
    cells.row(painter, buf, ns, 1, {
      { "a", 0x000000, 0 },
      { "b", 0xFFFFFF, 0 },
      { "c", 0xF0F0F0, 0 },
    })
    local chunks = painter.drawn[1]
    assert.equal(chunks[2][2], (chunks[3] or chunks[2])[2])
    assert.equal("bc", chunks[2][1])
  end)

  it("are free again for the next scene in the same place", function()
    cells.BUDGET, cells.RESERVE = 20, 0
    draw(cells.painter("Again"), 0, 20)
    local painter = cells.painter("Again")
    draw(painter, 500, 20)
    assert.equal(0, painter.borrowed)
    assert.equal(20, names("Again"))
  end)

  it("weigh the page behind a cell over its ink", function()
    local groups = {
      [cells.pair_of(0x101010, 0x000000)] = "same page",
      [cells.pair_of(0x808080, 0x909090)] = "same ink",
    }
    assert.equal("same page", cells.nearest(groups, cells.pair_of(0x808080, 0x080808)))
  end)
end)
