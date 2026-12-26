-- The panel with the whole editor, in real windows.
describe("fullscreen across tabs", function()
  local panel, buf, win, winwidth, winminwidth

  before_each(function()
    vim.cmd("silent! tabonly!")
    vim.cmd("silent! only!")
    package.loaded["yggdrasil.claude_panel"] = nil
    buf = vim.api.nvim_create_buf(false, true)
    package.loaded["claudecode.terminal"] = {
      get_active_terminal_bufnr = function()
        return buf
      end,
    }
    vim.g.yggdrasil_summon = false
    panel = require("yggdrasil.claude_panel")
    panel.setup()
    winwidth, winminwidth = vim.o.winwidth, vim.o.winminwidth
    vim.cmd.vsplit()
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
    panel.fullscreen()
    assert.is_true(panel.is_fullscreen())
  end)

  after_each(function()
    panel.leave_fullscreen()
    vim.g.yggdrasil_summon = nil
    package.loaded["claudecode.terminal"] = nil
    pcall(vim.api.nvim_del_augroup_by_name, "yggdrasil_claude_panel")
    vim.cmd("silent! tabonly!")
    vim.cmd("silent! only!")
  end)

  -- the guard and the way back run on the next tick
  local function settle()
    vim.wait(50, function()
      return false
    end)
  end

  it("lets Claire go to another tab and stay there", function()
    vim.cmd("noautocmd tabnew")
    local other = vim.api.nvim_get_current_win()
    vim.cmd("noautocmd tabprevious")
    vim.cmd.tabnext()
    settle()
    assert.equal(other, vim.api.nvim_get_current_win())
  end)

  it("gives the other tab its window sizes back", function()
    assert.equal(1, vim.o.winwidth)
    vim.cmd.tabnew()
    settle()
    assert.equal(winwidth, vim.o.winwidth)
    assert.equal(winminwidth, vim.o.winminwidth)
  end)

  it("has the whole editor again when Claire comes back", function()
    vim.cmd.tabnew()
    settle()
    assert.is_false(panel.is_fullscreen())
    vim.cmd.tabprevious()
    settle()
    assert.is_true(panel.is_fullscreen())
    assert.equal(win, vim.api.nvim_get_current_win())
  end)

  it("stays out of the way when its panel closed meanwhile", function()
    vim.cmd.tabnew()
    vim.api.nvim_win_close(win, true)
    vim.cmd.tabprevious()
    settle()
    assert.is_false(panel.is_fullscreen())
  end)
end)
