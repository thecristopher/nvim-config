local tab = require("yggdrasil.claude_panel.tab")

describe("a Claude tab per ticket", function()
  local path, bin, done
  before_each(function()
    path, bin, done = vim.env.PATH, vim.fn.tempname(), 0
    vim.fn.mkdir(bin, "p")
    -- stands in for the CLI: waits for one line, then leaves with it as its exit code
    vim.fn.writefile({ "#!/bin/sh", "read -r code", 'exit "$code"' }, bin .. "/claude")
    vim.uv.fs_chmod(bin .. "/claude", 493)
    vim.env.PATH = bin .. ":" .. path
  end)
  after_each(function()
    vim.env.PATH = path
    vim.cmd("silent! tabonly!")
    vim.fn.delete(bin, "rf")
  end)

  local function open(id)
    return tab.open({
      id = id,
      title = id .. " · Answer",
      prompt = "Which song, Inde?",
      dir = vim.fn.getcwd(),
      on_done = function()
        done = done + 1
      end,
    })
  end

  local function leave(buf, code)
    vim.fn.chansend(vim.bo[buf].channel, code .. "\r")
    assert.is_true(vim.wait(4000, function()
      return done == 1
    end, 10))
  end

  it("takes a whole tab named after the ticket", function()
    local origin = vim.api.nvim_get_current_win()
    assert.is_true(open("HAL-1"))
    assert.equal(2, #vim.api.nvim_list_tabpages())
    assert.equal("HAL-1 · Answer", vim.t.name)
    assert.is_true(tab.alive("HAL-1"))
    leave(vim.api.nvim_get_current_buf(), 0)
    assert.equal(1, #vim.api.nvim_list_tabpages())
    assert.equal(origin, vim.api.nvim_get_current_win())
    assert.is_false(tab.alive("HAL-1"))
  end)

  it("goes back to the Claude already on the ticket, even with its tab closed", function()
    open("HAL-2")
    local buf = vim.api.nvim_get_current_buf()
    vim.cmd.tabclose()
    assert.is_true(open("HAL-2"))
    assert.equal(buf, vim.api.nvim_get_current_buf())
    leave(buf, 0)
    assert.is_false(vim.api.nvim_buf_is_valid(buf))
  end)

  it("never pulls Malenia away from another tab when it ends", function()
    open("HAL-3")
    local buf = vim.api.nvim_get_current_buf()
    vim.cmd.tabfirst()
    vim.cmd.tabnew()
    local here = vim.api.nvim_get_current_win()
    leave(buf, 0)
    assert.equal(here, vim.api.nvim_get_current_win())
    assert.equal(2, #vim.api.nvim_list_tabpages())
  end)

  it("keeps the tab of a Claude that broke, so its error can be read", function()
    open("HAL-4")
    local buf = vim.api.nvim_get_current_buf()
    leave(buf, 3)
    assert.is_true(vim.api.nvim_buf_is_valid(buf))
    assert.is_false(tab.alive("HAL-4"))
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  it("closes a Claude whose work is done, started by its own launcher", function()
    local opened = tab.open({
      id = "sync",
      title = "Desk",
      launcher = { bin .. "/claude" },
      dir = vim.fn.getcwd(),
      on_done = function()
        done = done + 1
      end,
    })
    assert.is_true(opened)
    tab.finish("sync")
    assert.is_true(vim.wait(4000, function()
      return done == 1 and #vim.api.nvim_list_tabpages() == 1
    end, 10))
  end)

  it("shows its course and knows which Claude is on screen", function()
    tab.open({
      id = "HAL-5",
      title = "HAL-5",
      trail = "100% roses",
      prompt = "",
      dir = vim.fn.getcwd(),
    })
    local buf = vim.api.nvim_get_current_buf()
    assert.is_truthy(vim.wo.winbar:find("100%% roses", 1, true))
    tab.tell("HAL-5", "Ctrl-N open its PR")
    assert.is_truthy(vim.wo.winbar:find("roses%=Ctrl-N open its PR", 1, true))
    assert.equal("HAL-5", tab.current())
    tab.finish("HAL-5")
    assert.is_true(vim.wait(4000, function()
      return not vim.api.nvim_buf_is_valid(buf)
    end, 10))
    assert.is_nil(tab.current())
  end)

  it("opens nothing for a folder that is not there", function()
    local notify, told = vim.notify, 0
    vim.notify = function()
      told = told + 1
    end
    local missing = { id = "HAL-6", title = "HAL-6", dir = bin .. "/nowhere" }
    local opened = tab.open(missing)
    local quietly = tab.open(vim.tbl_extend("force", missing, { quiet = true }))
    vim.notify = notify
    assert.is_false(opened)
    assert.is_false(quietly)
    assert.is_false(tab.alive("HAL-6"))
    assert.equal(1, #vim.api.nvim_list_tabpages())
    assert.equal(2, told)
  end)

  it("leaves nothing behind when the job cannot start", function()
    local launcher = { bin .. "/not-there" }
    local dir = vim.fn.getcwd()
    assert.is_false(tab.open({ id = "HAL-7", title = "HAL-7", launcher = launcher, dir = dir }))
    assert.is_false(tab.alive("HAL-7"))
    assert.equal(1, #vim.api.nvim_list_tabpages())
  end)

  it("shows a quiet Claude that broke without pulling Inde to it", function()
    local here = vim.api.nvim_get_current_win()
    tab.open({
      id = "HAL-8",
      title = "HAL-8",
      dir = vim.fn.getcwd(),
      quiet = true,
      on_done = function()
        done = done + 1
      end,
    })
    local buf = assert(tab.buffer("HAL-8"))
    leave(buf, 3)
    assert.equal(1, #vim.fn.win_findbuf(buf))
    assert.equal(here, vim.api.nvim_get_current_win())
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  it("works out of Inde's sight until it is asked for", function()
    local here = vim.api.nvim_get_current_win()
    tab.open({
      id = "quiet",
      title = "Desk",
      prompt = "roses?",
      dir = vim.fn.getcwd(),
      quiet = true,
      on_done = function()
        done = done + 1
      end,
    })
    assert.equal(here, vim.api.nvim_get_current_win())
    assert.equal(1, #vim.api.nvim_list_tabpages())
    assert.is_true(tab.alive("quiet"))
    assert.is_false(tab.visible("quiet"))
    assert.is_true(tab.focus("quiet"))
    assert.is_true(tab.visible("quiet"))
    leave(vim.api.nvim_get_current_buf(), 0)
    assert.equal(here, vim.api.nvim_get_current_win())
  end)
end)
