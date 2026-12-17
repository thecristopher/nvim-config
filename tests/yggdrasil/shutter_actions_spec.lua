local actions = require("yggdrasil.shutter.actions")

-- every cell of a screen, with how deep it sits under the blades at one cover
local function cells(width, height, cover)
  local apothem = actions.apothem(width, height, cover)
  local normals = actions.normals(actions.turn(cover))
  local depths = {}
  for row = 0, height - 1 do
    for col = 0, width - 1 do
      local x, y = col - (width - 1) / 2, row - (height - 1) / 2
      table.insert(depths, (actions.depth(x, y, apothem, normals)))
    end
  end
  return depths
end

describe("cover", function()
  it("starts open before Claire travels", function()
    assert.equal(0, actions.cover(0))
  end)

  it("stays shut while Malenia's next set is announced", function()
    assert.equal(1, actions.cover((actions.CLOSE_UNTIL + actions.OPEN_FROM) / 2))
  end)

  it("ends open on Inde's project", function()
    assert.is_true(actions.cover(1) < 0.001)
  end)
end)

describe("depth", function()
  it("leaves every corner of Claire's screen clear while the iris is open", function()
    for _, depth in ipairs(cells(41, 13, 0)) do
      assert.is_true(depth <= 0)
    end
  end)

  it("covers every cell, the middle one too, once the blades meet", function()
    for _, depth in ipairs(cells(41, 13, 1)) do
      assert.is_true(depth > 0)
    end
  end)

  it("closes on the edges of Malenia's screen before the middle", function()
    local width, height = 41, 13
    local apothem = actions.apothem(width, height, 0.5)
    local normals = actions.normals(actions.turn(0.5))
    assert.is_true(actions.depth(0, 0, apothem, normals) <= 0)
    assert.is_true(actions.depth(20, 6, apothem, normals) > 0)
  end)
end)

describe("shade", function()
  it("leaves the opening for Inde's code unshaded", function()
    assert.equal(0, actions.shade(-3, 1))
  end)

  it("lights the edge of a blade brighter than its depth", function()
    assert.is_true(actions.shade(0.5, 2) > actions.shade(20, 2))
  end)

  it("tells two blades side by side apart", function()
    assert.is_not.equal(actions.shade(0.5, 1), actions.shade(0.5, 2))
  end)

  it("never sinks below the darkest shade", function()
    assert.equal(1, actions.shade(500, 1))
  end)
end)

describe("row", function()
  it("spans the whole width of Claire's screen", function()
    local width, height = 37, 11
    local runs = actions.row(width, height, 5, 6, actions.normals(0.3))
    local total = 0
    for _, run in ipairs(runs) do
      total = total + run[1]
    end
    assert.equal(width, total)
  end)

  it("opens the middle of the row and covers both ends halfway through", function()
    local runs = actions.row(37, 11, 5, 6, actions.normals(0.3))
    assert.is_true(runs[1][2] > 0)
    assert.is_true(runs[#runs][2] > 0)
    local opened = vim.tbl_filter(function(run)
      return run[2] == 0
    end, runs)
    assert.equal(1, #opened)
  end)
end)

describe("flash", function()
  it("stays dark while Malenia's set is announced", function()
    assert.equal(0, actions.flash(actions.OPEN_FROM - 0.01))
  end)

  it("fires at its brightest as the blades open", function()
    assert.equal(actions.FLASH.peak, actions.flash(actions.OPEN_FROM))
  end)

  it("has faded before Inde sees the code", function()
    assert.equal(0, actions.flash(actions.OPEN_FROM + actions.FLASH.length + 0.01))
  end)
end)
