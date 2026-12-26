-- a real nvim on the other end, since only one with a user in it has an insert mode to leave
describe("something ready while you type", function()
  local child

  local function lua(code)
    return vim.rpcrequest(child, "nvim_exec_lua", code, {})
  end

  before_each(function()
    child = vim.fn.jobstart(
      { vim.v.progpath, "--embed", "--headless", "--clean", "-n" },
      { rpc = true }
    )
    vim.rpcrequest(child, "nvim_set_option_value", "rtp", vim.o.rtp, {})
    lua([[
      opened, told = 0, 0
      vim.notify = function() told = told + 1 end
      function ready()
        require("yggdrasil.ui.ready").open("Vows", function() opened = opened + 1 end)
      end
    ]])
  end)

  after_each(function()
    vim.fn.jobstop(child)
  end)

  local function opened_soon()
    return vim.wait(1000, function()
      return lua("return opened") == 1
    end, 10)
  end

  it("opens at once in normal mode", function()
    lua("ready()")
    assert.same({ 1, 0 }, lua("return { opened, told }"))
  end)

  it("lets Inde finish her line first, then opens once", function()
    vim.rpcrequest(child, "nvim_input", "iDear Claire")
    lua("ready()")
    vim.rpcrequest(child, "nvim_input", ", my love")
    vim.wait(100)
    assert.same({ 0, 1 }, lua("return { opened, told }"))
    vim.rpcrequest(child, "nvim_input", "<Esc>")
    assert.is_true(opened_soon())
    vim.rpcrequest(child, "nvim_input", "a<Esc>")
    vim.wait(100)
    assert.equal(1, lua("return opened"))
    assert.same(
      { "Dear Claire, my love" },
      vim.rpcrequest(child, "nvim_buf_get_lines", 0, 0, -1, false)
    )
  end)

  it("waits for a terminal too", function()
    lua("vim.cmd.terminal('cat') vim.cmd.startinsert()")
    vim.wait(100)
    lua("ready()")
    assert.equal(0, lua("return opened"))
    vim.rpcrequest(child, "nvim_input", "<C-\\><C-n>")
    assert.is_true(opened_soon())
  end)
end)
