describe("the desk's inbox", function()
  local desk, dir, opened, focused, mode, before, get_mode

  before_each(function()
    dir, opened, focused, mode, before = vim.fn.tempname(), {}, true, "n", {}
    vim.fn.mkdir(dir .. "/inbox", "p")
    vim.fn.writefile({ vim.json.encode({ state_dir = dir }) }, dir .. "/config.json")
    vim.g.yggdrasil_desk_config = dir .. "/config.json"
    local fakes = {
      ["yggdrasil.claude_panel.tab"] = {
        open = function(opts)
          table.insert(opened, opts.id)
          return true
        end,
      },
      ["yggdrasil.terminal"] = {
        focused = function()
          return focused
        end,
      },
      ["yggdrasil.desk.sync"] = { watch = function() end },
    }
    for name, fake in pairs(fakes) do
      before[name] = package.loaded[name] or false
      package.loaded[name] = fake
    end
    get_mode = vim.api.nvim_get_mode
    rawset(vim.api, "nvim_get_mode", function()
      return { mode = mode, blocking = false }
    end)
    package.loaded["yggdrasil.desk"] = nil
    desk = require("yggdrasil.desk")
    desk.FALLBACK_MS = 100
    local request = { kind = "implement", key = "HAL-1", queue_id = "vow" }
    vim.fn.writefile({ vim.json.encode(request) }, dir .. "/inbox/vow.json")
  end)
  after_each(function()
    rawset(vim.api, "nvim_get_mode", get_mode)
    for name, module in pairs(before) do
      package.loaded[name] = module or nil
    end
    package.loaded["yggdrasil.desk"] = nil
    vim.g.yggdrasil_desk_config = nil
    vim.fn.delete(dir, "rf")
  end)

  it("opens what Claire asked for", function()
    desk.setup()
    assert.same({ "HAL-1" }, opened)
  end)

  it("never takes the keys Inde types in a terminal or the command line", function()
    mode = "t"
    desk.setup()
    assert.same({}, opened)
    local answer = table.concat(vim.fn.readfile(dir .. "/outbox/vow.json"))
    assert.is_truthy(answer:find("run :DeskImplement HAL-1", 1, true))
  end)

  it("waits for the nvim in front before one out of sight takes it", function()
    focused = false
    desk.setup()
    assert.same({}, opened)
    assert.is_true(vim.wait(2000, function()
      return #opened == 1
    end, 10))
  end)

  it("leaves to the nvim in front what it already took", function()
    focused = false
    desk.setup()
    vim.fn.delete(dir .. "/inbox/vow.json")
    vim.wait(300)
    assert.same({}, opened)
  end)
end)
