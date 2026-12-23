-- Run the actual poll callback with an offline player. Neither albums nor lyrics touch a service.
describe("music panel", function()
  local system, columns, lines, listener
  local loaded = {}
  local mocks = {
    "music",
    "music.tint",
    "themes",
    "music.service",
    "music.center",
    "music.cover",
    "music.lyrics",
    "music.library",
    "music.panel",
    "skin",
    "franchise",
  }
  before_each(function()
    columns, lines, system = vim.o.columns, vim.o.lines, vim.system
    for _, name in ipairs(mocks) do
      loaded[name] = package.loaded["yggdrasil." .. name]
      package.loaded["yggdrasil." .. name] = nil
    end
    local lore = require("yggdrasil.franchise.actions").lore("elizabeth")
    package.loaded["yggdrasil.franchise"] = {
      current = function()
        return lore
      end,
    }
    package.loaded["yggdrasil.skin"] = {
      border = function()
        return "rounded"
      end,
      title = function(text)
        return text
      end,
    }
    package.loaded["yggdrasil.themes"] = {
      palette = function()
        return { base = "#111111", text = "#FFFFFF", yellow = "#FFDD00" }
      end,
    }
    package.loaded["yggdrasil.music.tint"] = { follow = function() end }
    package.loaded["yggdrasil.music.cover"] = { fetch = function() end }
    package.loaded["yggdrasil.music.lyrics"] = {
      fetch = function(_, cb)
        cb(false)
      end,
    }
    package.loaded["yggdrasil.music.library"] = {
      info = function()
        return false, "0 plays"
      end,
    }
  end)
  after_each(function()
    vim.system = system
    if listener then
      vim.api.nvim_del_autocmd(listener)
    end
    require("yggdrasil.music.panel").close()
    vim.o.columns, vim.o.lines = columns, lines
    for _, name in ipairs(mocks) do
      package.loaded["yggdrasil." .. name] = loaded[name]
    end
  end)
  it("syncs new likes and leaves the service alone when removing a favorite", function()
    vim.o.columns, vim.o.lines = 110, 40
    local added = false
    local writes = {}
    package.loaded["yggdrasil.music.library"].toggle = function(_, done)
      added = not added
      done(added)
    end
    package.loaded["yggdrasil.music.service"] = {
      run = function(action, track, source)
        table.insert(writes, { action, track.title, source })
      end,
    }
    local panel = require("yggdrasil.music.panel")
    panel.open(
      { title = "Date", artist = "Claire Redfield", album = "Inde", playing = false },
      "cider"
    )
    local like = vim.fn.maparg("f", "n", false, true).callback
    like()
    like()
    assert.same({ { "save", "Date", "cider" } }, writes)
  end)
  it("centers the album and pins a compact player while Claire edits", function()
    vim.o.columns, vim.o.lines = 110, 40
    local panel = require("yggdrasil.music.panel")
    local editor = vim.api.nvim_get_current_win()
    panel.open(
      { title = "Date", artist = "Claire Redfield", album = "Inde", playing = false },
      "music"
    )
    local win = vim.api.nvim_get_current_win()
    vim.fn.maparg("a", "n", false, true).callback()
    assert.equal(72, vim.api.nvim_win_get_width(win))
    assert.is_truthy(vim.wo[win].winhighlight:find("YggMusicGlow"))
    vim.fn.maparg("m", "n", false, true).callback()
    assert.equal(editor, vim.api.nvim_get_current_win())
    assert.is_true(panel.is_open())
    assert.equal(52, vim.api.nvim_win_get_width(win))
    assert.equal(10, vim.api.nvim_win_get_height(win))
  end)
  it("publishes the new track before listeners read it and adapts to short windows", function()
    vim.o.columns, vim.o.lines = 100, 35
    local music = require("yggdrasil.music")
    local panel = require("yggdrasil.music.panel")
    local title = "First"
    rawset(vim, "system", function(_, _, cb)
      cb({
        code = 0,
        stdout = vim.json.encode({
          status = "ok",
          is_playing = false,
          info = { name = title, artistName = ("A"):rep(50) },
        }) .. "\n200",
      })
    end)
    local observed = {}
    listener = vim.api.nvim_create_autocmd("User", {
      pattern = "YggdrasilMusicChanged",
      callback = function()
        local track = music.now_playing()
        table.insert(observed, track and track.title or "")
      end,
    })
    music.poll()
    assert.is_true(vim.wait(500, function()
      return #observed == 1
    end))
    music.open()
    assert.is_true(panel.is_open())
    title = "Second"
    music.poll()
    assert.is_true(vim.wait(500, function()
      return #observed == 2
    end))
    assert.same({ "First", "Second" }, observed)
    assert.is_truthy(vim.api.nvim_buf_get_lines(0, 1, 2, false)[1]:find("Second"))
    vim.fn.maparg("<Tab>", "n", false, true).callback()
    assert.equal(72, vim.api.nvim_win_get_width(0))
    vim.o.lines = 15
    panel.resize()
    assert.equal(10, vim.api.nvim_win_get_height(0))
    vim.o.columns = 40
    panel.resize()
    assert.is_false(panel.is_open())
  end)
end)
