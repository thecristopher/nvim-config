describe("quiet music changes", function()
  local saved, system, notify, enabled, listener
  local names = {
    "music",
    "music.panel",
    "music.ticker",
    "music.tint",
    "music.library",
    "music.recap",
    "voice",
  }
  local title, counted, announced, spoken, changed, lyric

  before_each(function()
    saved = {}
    for _, name in ipairs(names) do
      saved[name] = package.loaded["yggdrasil." .. name]
    end
    system, notify, enabled = vim.system, vim.notify, vim.g.yggdrasil_music
    vim.g.yggdrasil_music = true
    title, counted, announced, spoken, changed, lyric = "Claire's Waltz", 0, 0, 0, 0, nil
    package.loaded["yggdrasil.music"] = nil
    package.loaded["yggdrasil.music.panel"] = { update = function() end }
    package.loaded["yggdrasil.music.ticker"] = {
      start = function() end,
      stop = function() end,
      line = function()
        return lyric
      end,
    }
    package.loaded["yggdrasil.music.tint"] = { follow = function() end }
    package.loaded["yggdrasil.music.library"] = {
      count = function()
        counted = counted + 1
      end,
    }
    package.loaded["yggdrasil.music.recap"] = { record = function() end }
    package.loaded["yggdrasil.voice"] = {
      say = function()
        spoken = spoken + 1
      end,
    }
    vim.notify = function()
      announced = announced + 1
    end
    rawset(vim, "system", function(_, _, cb)
      cb({
        code = 0,
        stdout = vim.json.encode({
          status = "ok",
          is_playing = true,
          info = { name = title, artistName = "Inde Navarrete" },
        }) .. "\n200",
      })
    end)
    listener = vim.api.nvim_create_autocmd("User", {
      pattern = "YggdrasilMusicChanged",
      callback = function()
        changed = changed + 1
      end,
    })
  end)

  after_each(function()
    rawset(vim, "system", system)
    vim.notify, vim.g.yggdrasil_music = notify, enabled
    vim.api.nvim_del_autocmd(listener)
    for _, name in ipairs(names) do
      package.loaded["yggdrasil." .. name] = saved[name]
    end
  end)

  it("updates Claire's song and history without a popup or character dialogue", function()
    local music = require("yggdrasil.music")
    music.poll()
    assert.is_true(vim.wait(500, function()
      return changed == 1
    end))
    title = "Malenia's Serenade"
    music.poll()
    assert.is_true(vim.wait(500, function()
      return changed == 2
    end))
    assert.equal(2, counted)
    assert.equal(0, announced)
    assert.equal(0, spoken)
    assert.truthy(music.statusline():find(title, 1, true))
    lyric = "Stay beside me, Cris"
    assert.truthy(music.statusline():find(lyric, 1, true))
    vim.g.yggdrasil_music = false
    lyric = nil
    music.poll()
    assert.equal("", music.statusline())
  end)
end)
