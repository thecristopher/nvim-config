-- a path a terminal printed, clicked while nvim stands in another folder
describe("a file link in a terminal", function()
  local links = require("yggdrasil.links")
  local folder, buf, mouse, panel

  before_each(function()
    folder = vim.fn.tempname()
    vim.fn.mkdir(folder .. "/love", "p")
    folder = assert(vim.uv.fs_realpath(folder))
    vim.fn.writefile({ "Dear Inde", "I do" }, folder .. "/love/vows.txt")
    panel = package.loaded["yggdrasil.claude_panel"] or false
    package.loaded["yggdrasil.claude_panel"] = { leave_fullscreen = function() end }
    vim.cmd("botright new")
    vim.fn.jobstart({ "echo", "love/vows.txt:2" }, { term = true, cwd = folder })
    buf = vim.api.nvim_get_current_buf()
    vim.wait(2000, function()
      return vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1]:find("vows", 1, true) ~= nil
    end)
    mouse = vim.fn.getmousepos
    local win = vim.api.nvim_get_current_win()
    rawset(vim.fn, "getmousepos", function()
      return { winid = win, line = 1, column = 3 }
    end)
  end)

  after_each(function()
    rawset(vim.fn, "getmousepos", mouse)
    package.loaded["yggdrasil.claude_panel"] = panel or nil
    vim.cmd("silent! %bwipeout!")
    vim.fn.delete(folder, "rf")
  end)

  it("opens from the folder Claire's terminal was started in", function()
    links.open_under_mouse()
    assert.equal(folder .. "/love/vows.txt", vim.api.nvim_buf_get_name(0))
    assert.equal(2, vim.api.nvim_win_get_cursor(0)[1])
  end)

  it("opens from nvim's folder when a notification carries it", function()
    local start = vim.fn.getcwd()
    vim.cmd("botright new")
    vim.bo.buftype, vim.bo.filetype = "nofile", "snacks_notif"
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { "love/vows.txt:2" })
    local win = vim.api.nvim_get_current_win()
    rawset(vim.fn, "getmousepos", function()
      return { winid = win, line = 1, column = 3 }
    end)
    vim.fn.chdir(folder)
    links.open_under_mouse()
    vim.fn.chdir(start)
    assert.equal(folder .. "/love/vows.txt", vim.api.nvim_buf_get_name(0))
  end)
end)
