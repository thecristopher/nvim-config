describe("the logins of several nvims", function()
  local file = vim.fn.stdpath("state") .. "/yggdrasil_logins.json"
  local logins, uis, notify, other, told

  local function state()
    return vim.json.decode(table.concat(vim.fn.readfile(file), "\n"))
  end

  local function hold(pid)
    local held = { busy_until = os.time() + 300, pid = pid }
    vim.fn.writefile({ vim.json.encode(held) }, file)
  end

  local function finished()
    return vim.wait(5000, function()
      return vim.uv.fs_stat(file) ~= nil and state().last ~= nil and state().pid == nil
    end, 10)
  end

  before_each(function()
    vim.fn.delete(file)
    uis, notify, told = vim.api.nvim_list_uis, vim.notify, {}
    rawset(vim.api, "nvim_list_uis", function()
      return { {} }
    end)
    rawset(vim, "notify", function(text)
      table.insert(told, text)
    end)
    vim.g.yggdrasil_login_list = {
      { name = "Haligtree", login = { "sh", "-c", "echo Malenia sleeps >&2; exit 1" } },
    }
    package.loaded["yggdrasil.logins"] = nil
    logins = require("yggdrasil.logins")
    other = vim.fn.jobstart({ vim.v.progpath, "--headless", "--clean" })
  end)
  after_each(function()
    vim.fn.jobstop(other)
    rawset(vim.api, "nvim_list_uis", uis)
    rawset(vim, "notify", notify)
    vim.g.yggdrasil_login_list = nil
    package.loaded["yggdrasil.logins"] = nil
    pcall(vim.api.nvim_del_augroup_by_name, "yggdrasil_logins")
    vim.fn.delete(file)
  end)

  it("leave alone the one that is logging in", function()
    hold(vim.fn.jobpid(other))
    logins.ensure()
    vim.wait(200)
    assert.is_nil(state().last)
  end)

  it("take over on focus once that one died", function()
    logins.setup()
    hold(vim.fn.jobpid(other))
    vim.fn.jobstop(other)
    vim.fn.jobwait({ other }, 5000)
    vim.api.nvim_exec_autocmds("FocusGained", {})
    assert.is_true(finished())
  end)

  it("keep why one failed out of the disk", function()
    logins.ensure()
    assert.is_true(finished())
    local rows = table.concat(logins.hub_item().check(), "\n")
    assert.is_truthy(rows:find("Malenia sleeps", 1, true))
    assert.is_nil(table.concat(vim.fn.readfile(file), "\n"):find("Malenia sleeps", 1, true))
  end)

  it("are left for the next one when Claire closes nvim halfway", function()
    vim.g.yggdrasil_login_list = { { name = "Haligtree", login = { "sleep", "5" } } }
    logins.setup()
    logins.ensure()
    assert.equal(vim.uv.os_getpid(), state().pid)
    vim.api.nvim_exec_autocmds("VimLeavePre", { group = "yggdrasil_logins" })
    assert.is_nil(state().pid)
    assert.is_true(state().cut)
  end)
end)
