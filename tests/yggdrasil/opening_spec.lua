describe("opening window", function()
  local opening, stubs, shown

  local function stub(name, value)
    stubs[name] = package.loaded[name]
    package.loaded[name] = value
  end

  local function float()
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.wo[win].winhighlight == "Normal:YggOpeningNight" then
        return win
      end
    end
  end

  local tick
  before_each(function()
    stubs, shown = {}, { columns = vim.o.columns, lines = vim.o.lines }
    vim.o.columns, vim.o.lines = 120, 40
    stub("yggdrasil.motion", {
      enabled = function()
        return true
      end,
      loop = function(opts)
        tick = opts.on_tick
        return { stop = function() end }
      end,
    })
    stub("yggdrasil.title", { start_music = function() end })
    stub("yggdrasil.opening", nil)
    opening = require("yggdrasil.opening")
    opening.setup()
    opening.play(error)
    vim.wait(3000, function()
      return float() ~= nil
    end)
  end)

  after_each(function()
    opening.close()
    pcall(vim.api.nvim_del_augroup_by_name, "yggdrasil_opening")
    for _, name in ipairs({ "yggdrasil.motion", "yggdrasil.title", "yggdrasil.opening" }) do
      package.loaded[name] = stubs[name]
    end
    vim.o.columns, vim.o.lines = shown.columns, shown.lines
  end)

  it("keeps Claire's tree on screen when the terminal settles its size", function()
    tick(1000)
    vim.o.columns, vim.o.lines = 100, 30
    vim.api.nvim_exec_autocmds("VimResized", {})
    local win = assert(float())
    assert.equal(100, vim.api.nvim_win_get_width(win))
    assert.equal(30, vim.api.nvim_win_get_height(win))
    assert.is_nil(tick(7000))
  end)

  it("gives the screen back when Malenia leaves it no room", function()
    vim.o.columns = 60
    vim.api.nvim_exec_autocmds("VimResized", {})
    assert.is_nil(float())
  end)

  it("lifts on its own at the end", function()
    assert.is_false(tick(60000))
    assert.is_nil(float())
  end)
end)
