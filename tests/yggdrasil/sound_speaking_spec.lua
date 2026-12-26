local speaking = require("yggdrasil.sound.speaking")
local actions = require("yggdrasil.sound.actions")

local FILE = vim.fn.stdpath("state") .. "/yggdrasil_speaking.json"

local function keep(pid, seconds)
  vim.fn.writefile({ vim.json.encode({ pid = pid, ["until"] = os.time() + seconds }) }, FILE)
end

describe("speaking out loud", function()
  before_each(function()
    os.remove(FILE)
  end)

  it("lets Claire take the word when nobody has it", function()
    assert.is_true(speaking.claim())
    assert.is_false(speaking.elsewhere())
  end)

  it("keeps Claire quiet while Malenia speaks in another editor", function()
    keep(vim.uv.os_getppid(), 20)
    assert.is_true(speaking.elsewhere())
    assert.is_false(speaking.claim())
  end)

  it("never waits for an editor that is gone", function()
    keep(2 ^ 30, 20)
    assert.is_true(speaking.claim())
  end)

  it("never waits past the longest line", function()
    keep(vim.uv.os_getppid(), -1)
    assert.is_true(speaking.claim())
  end)

  it("gives back only its own word", function()
    keep(vim.uv.os_getppid(), 20)
    speaking.release()
    assert.is_true(speaking.elsewhere())
  end)

  it("reads a broken stamp as silence", function()
    assert.is_false(actions.speaks_elsewhere(nil, 1, 0, function()
      return true
    end))
  end)
end)
