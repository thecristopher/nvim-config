-- The music under a voice, with a stand in for Music.app so nothing here moves the real volume.
describe("ducking", function()
  local FILE = vim.fn.stdpath("state") .. "/yggdrasil_music_duck.json"
  -- a pid no process has
  local GONE = 2 ^ 30
  local duck, volume, system, has

  before_each(function()
    package.loaded["yggdrasil.music.duck"] = nil
    package.loaded["yggdrasil.music"] = {
      now_playing = function()
        return { playing = true }, "music"
      end,
    }
    package.loaded["yggdrasil.sound"] = {
      speaking = function()
        return false
      end,
    }
    os.remove(FILE)
    volume, system, has = 80, vim.system, vim.fn.has
    rawset(vim.fn, "has", function(name)
      return name == "mac" and 1 or has(name)
    end)
    rawset(vim, "system", function(cmd, _, on_exit)
      local set = cmd[3]:match("set sound volume to (%d+)")
      volume = tonumber(set) or volume
      if on_exit then
        on_exit({ code = 0, stdout = volume .. "\n" })
      end
      return {
        wait = function() end,
      }
    end)
    duck = require("yggdrasil.music.duck")
  end)

  after_each(function()
    rawset(vim, "system", system)
    rawset(vim.fn, "has", has)
    package.loaded["yggdrasil.music"] = nil
    package.loaded["yggdrasil.sound"] = nil
    os.remove(FILE)
  end)

  local function keep(record)
    vim.fn.writefile({ vim.json.encode(record) }, FILE)
  end

  local function settle()
    vim.wait(40, function()
      return false
    end)
  end

  it("keeps where the music was while Claire speaks", function()
    duck.duck()
    settle()
    assert.equal(24, volume)
    local kept = vim.json.decode(vim.fn.readfile(FILE)[1])
    assert.same({ original = 80, lowered = 24, pid = vim.fn.getpid() }, kept)
  end)

  it("brings it back and forgets it", function()
    duck.duck()
    settle()
    duck.restore()
    vim.wait(3000, function()
      return vim.uv.fs_stat(FILE) == nil
    end, 20)
    assert.equal(80, volume)
    assert.is_nil(vim.uv.fs_stat(FILE))
  end)

  it("comes from the volume another editor lowered it from", function()
    volume = 24
    keep({ original = 80, lowered = 24, pid = vim.uv.os_getppid() })
    duck.duck()
    settle()
    assert.equal(24, volume)
    duck.release()
    assert.equal(80, volume)
  end)

  it("leaves it down for the editor that took it over", function()
    duck.duck()
    settle()
    keep({ original = 80, lowered = 24, pid = vim.uv.os_getppid() })
    duck.release()
    assert.equal(24, volume)
    assert.is_not_nil(vim.uv.fs_stat(FILE))
  end)

  it("brings back what a crashed editor left low", function()
    volume = 24
    keep({ original = 80, lowered = 24, pid = GONE })
    duck.recover()
    settle()
    assert.equal(80, volume)
    assert.is_nil(vim.uv.fs_stat(FILE))
  end)

  it("respects the volume Inde chose after a crash", function()
    volume = 50
    keep({ original = 80, lowered = 24, pid = GONE })
    duck.recover()
    settle()
    assert.equal(50, volume)
  end)

  it("never touches the music of an editor still open", function()
    volume = 24
    keep({ original = 80, lowered = 24, pid = vim.uv.os_getppid() })
    duck.recover()
    settle()
    assert.equal(24, volume)
  end)
end)
