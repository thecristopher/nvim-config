describe("the title screen", function()
  local title, kept
  local names = { "yggdrasil.motion", "yggdrasil.sound", "yggdrasil.voice", "yggdrasil.title" }

  before_each(function()
    kept = {}
    for _, name in ipairs(names) do
      kept[name] = package.loaded[name]
    end
    package.loaded["yggdrasil.motion"] = {
      enabled = function()
        return true
      end,
      loop = function()
        return { stop = function() end }
      end,
    }
    package.loaded["yggdrasil.sound"] = { play = function() end }
    package.loaded["yggdrasil.voice"] = { say = function() end }
    package.loaded["yggdrasil.title"] = nil
    title = require("yggdrasil.title")
    title.setup()
    title.show()
  end)

  after_each(function()
    title.close()
    vim.api.nvim_del_augroup_by_name("yggdrasil_title")
    for _, name in ipairs(names) do
      package.loaded[name] = kept[name]
    end
  end)

  local function press(key)
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, false, true), "tx", false)
    vim.wait(20)
  end

  it("stays while Inde moves the mouse and lifts with a key", function()
    local before = #vim.api.nvim_list_wins()
    press("<MouseMove>")
    press("<LeftMouse>")
    assert.equal(before, #vim.api.nvim_list_wins())
    press("j")
    assert.equal(before - 1, #vim.api.nvim_list_wins())
  end)
end)
