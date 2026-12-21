describe("companion statusline", function()
  local music, approval, columns, buffer, terminal, sections, opened
  before_each(function()
    music, approval = package.loaded["yggdrasil.music"], package.loaded["yggdrasil.approval"]
    columns, buffer = vim.o.columns, vim.api.nvim_get_current_buf()
    opened = {}
    package.loaded["yggdrasil.music"] = {
      statusline = function()
        return "Inde's song"
      end,
      open = function()
        table.insert(opened, "music")
      end,
    }
    package.loaded["yggdrasil.approval"] = {
      statusline = function()
        return "Claire's approval"
      end,
      show = function()
        table.insert(opened, "approval")
      end,
    }
    sections = require("plugins.ui")[1].opts().sections
  end)
  after_each(function()
    package.loaded["yggdrasil.music"], package.loaded["yggdrasil.approval"] = music, approval
    vim.o.columns = columns
    vim.api.nvim_set_current_buf(buffer)
    if terminal then
      vim.api.nvim_buf_delete(terminal, { force = true })
      terminal = nil
    end
  end)

  it("wires Inde's music and Claire's approval to the bar and their panels", function()
    local song, bond = sections.lualine_x[1], sections.lualine_y[2]
    assert.equal("Inde's song", song[1]())
    assert.equal("Claire's approval", bond[1]())
    song.on_click()
    bond.on_click()
    assert.same({ "music", "approval" }, opened)
  end)

  it("keeps both components in a terminal from 100 columns", function()
    local song, bond = sections.lualine_x[1], sections.lualine_y[2]
    terminal = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(terminal)
    vim.api.nvim_open_term(terminal, {})
    vim.o.columns = 100
    assert.is_true(song.cond())
    assert.is_true(bond.cond())
    vim.o.columns = 99
    assert.is_false(song.cond())
    assert.is_false(bond.cond())
    local context = require("yggdrasil.chrome.actions").in_context
    assert.is_true(context("music", "", "lua", "i"))
    assert.is_true(context("approval", "", "lua", "i"))
  end)
end)
