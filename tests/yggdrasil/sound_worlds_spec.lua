-- Which file reaches the player when a world has music of its own.
describe("a world's own music", function()
  local sound, themes, current, uis, played, saved

  before_each(function()
    saved = {
      player = package.loaded["yggdrasil.sound.player"],
      sound = package.loaded["yggdrasil.sound"],
      switch = vim.g.yggdrasil_sound,
    }
    played = {}
    package.loaded["yggdrasil.sound.player"] = {
      ready = function()
        return true
      end,
      play = function(_, _, file)
        table.insert(played, (file:gsub("^.*/sounds/elizabeth/", "")))
        return true
      end,
      stop = function() end,
    }
    package.loaded["yggdrasil.sound"] = nil
    sound = require("yggdrasil.sound")
    themes = require("yggdrasil.themes")
    current, uis = themes.current, vim.api.nvim_list_uis
    vim.g.yggdrasil_sound = true
    rawset(vim.api, "nvim_list_uis", function()
      return { {} }
    end)
  end)

  after_each(function()
    rawset(themes, "current", current)
    rawset(vim.api, "nvim_list_uis", uis)
    package.loaded["yggdrasil.sound.player"] = saved.player
    package.loaded["yggdrasil.sound"] = saved.sound
    vim.g.yggdrasil_sound = saved.switch
  end)

  local function visit(region)
    rawset(themes, "current", function()
      return { name = region }
    end)
  end

  it("opens and rests with the world Claire is in", function()
    visit("shadowfell")
    sound.play("title")
    sound.play("rest")
    assert.same({ "worlds/shadowfell/title.m4a", "worlds/shadowfell/rest.m4a" }, played)
  end)

  it("keeps the tree's own theme until Inde chooses where to go", function()
    visit("limbo")
    sound.play("title", { shared = true })
    assert.same({ "title.m4a" }, played)
  end)

  it("falls back to the shared sound for what a world does not bring", function()
    visit("limgrave")
    sound.play("portal")
    assert.same({ "portal.wav" }, played)
  end)

  it("rests with the shared theme in a world without music", function()
    visit("haligtree")
    sound.play("rest")
    assert.same({ "rest.m4a" }, played)
  end)
end)
