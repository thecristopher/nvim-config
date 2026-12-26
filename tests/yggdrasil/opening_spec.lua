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

  local function press(key)
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, false, true), "tx", false)
    vim.wait(20)
  end

  it("keeps playing while Inde moves the mouse, and lifts with a key", function()
    press("<MouseMove>")
    press("<LeftMouse>")
    assert.is_truthy(float())
    press("j")
    assert.is_nil(float())
  end)

  it("lifts on its own at the end", function()
    assert.is_false(tick(60000))
    assert.is_nil(float())
  end)

  describe("on the first start of the week", function()
    local applied, due, music, themes, apply, shared
    before_each(function()
      opening.close()
      applied, due, music = nil, true, 0
      stub("yggdrasil.sound", {
        play = function(event, opts)
          if event == "title" then
            shared = opts and opts.shared
          end
          return { kill = function() end }
        end,
      })
      package.loaded["yggdrasil.title"].start_music = function()
        music = music + 1
      end
      themes = require("yggdrasil.themes")
      apply = themes.apply
      rawset(themes, "apply", function(name)
        applied = name
      end)
      local journey = require("yggdrasil.opening.journey")
      rawset(journey, "due", function()
        return due
      end)
      rawset(journey, "remember", function()
        due = false
      end)
      opening.greet(error)
      vim.wait(3000, function()
        return float() ~= nil
      end)
    end)

    after_each(function()
      opening.close()
      rawset(themes, "apply", apply)
      package.loaded["yggdrasil.opening.journey"] = nil
      package.loaded["yggdrasil.sound"] = stubs["yggdrasil.sound"]
    end)

    it("grows at its own pace while the mouse moves, and skips ahead with a click", function()
      tick(1000)
      press("<MouseMove>")
      press("<CR>")
      -- the key skipped the growth, so the next one already chooses
      press("<LeftMouse>")
      press("<LeftRelease>")
      tick(1066)
      press("<CR>")
      press("<MouseMove>")
      tick(1132)
      assert.equal(0, music)
      press("<LeftMouse>")
      press("<LeftRelease>")
      tick(1200)
      assert.equal(1, music)
      assert.is_truthy(float())
    end)

    it("takes Claire through the tree to the world she picks and its opening", function()
      tick(7000)
      press("<CR>")
      assert.is_nil(applied)
      tick(7000 + 3000)
      tick(7000 + 3066)
      assert.is_string(applied)
      assert.equal(1, music)
      assert.is_nil(tick(12000))
      assert.is_false(tick(12000 + 60000))
      assert.is_nil(float())
      assert.is_false(due)
    end)

    it("plays the tree's theme, not the last world's, while Claire chooses", function()
      assert.is_true(shared)
      assert.equal(0, music)
    end)

    it("keeps the week's world when Inde presses escape", function()
      tick(7000)
      press("<Esc>")
      tick(7000 + 3000)
      tick(7000 + 3066)
      assert.is_nil(applied)
      assert.equal(1, music)
    end)

    it("fits the new size in the middle of the choice", function()
      tick(7000)
      vim.o.columns, vim.o.lines = 100, 30
      vim.api.nvim_exec_autocmds("VimResized", {})
      assert.is_nil((tick(7100)))
      local win = assert(float())
      assert.equal(100, vim.api.nvim_win_get_width(win))
    end)
  end)
end)
