-- Ctrl+click asks for a definition only over code
local dive = require("yggdrasil.dive")

describe("Ctrl+click", function()
  local getmousepos = vim.fn.getmousepos
  local jumps

  before_each(function()
    jumps = 0
    package.loaded["yggdrasil.links"] = {
      open_if_under_mouse = function()
        return false
      end,
    }
    package.loaded["yggdrasil.combat"] = { arm_lockon = function() end }
    Snacks = {
      picker = {
        lsp_definitions = function()
          jumps = jumps + 1
        end,
      },
    }
  end)

  after_each(function()
    vim.fn.getmousepos = getmousepos
    package.loaded["yggdrasil.links"] = nil
    package.loaded["yggdrasil.combat"] = nil
    Snacks = nil
  end)

  local function click(line)
    ---@diagnostic disable-next-line: duplicate-set-field
    vim.fn.getmousepos = function()
      return { winid = vim.api.nvim_get_current_win(), line = line, column = 1 }
    end
    dive.handlers.definition_at_mouse()
  end

  it("does nothing on the winbar over Claire's file", function()
    assert.has_no.errors(function()
      click(0)
    end)
    assert.equal(0, jumps)
  end)

  it("jumps from the code Malenia clicked", function()
    click(1)
    assert.equal(1, jumps)
  end)
end)
