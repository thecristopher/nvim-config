describe("the rest another tab of Ghostty began", function()
  local shared, ghostty, available, file

  before_each(function()
    ghostty = require("yggdrasil.rest.ghostty")
    shared = require("yggdrasil.rest.shared")
    available = ghostty.available
    rawset(ghostty, "available", function()
      return true
    end)
    file = vim.fn.stdpath("state") .. "/yggdrasil_rest"
    shared.start()
  end)

  after_each(function()
    ghostty.available = available
    vim.fn.delete(file)
  end)

  local function another_tab(state)
    local seconds, micros = vim.uv.gettimeofday()
    local at = seconds * 1000 + math.floor(micros / 1000) + 5
    vim.fn.writefile({ ("%s %d"):format(state, at) }, file)
  end

  it("waits while Claire writes, and comes once she is back in normal mode", function()
    another_tab("rest")
    assert.is_nil(shared.pending(false, { mode = "i", own = 60000 }))
    assert.is_nil(shared.pending(false, { mode = "t", own = 60000 }))
    assert.equal("rest", shared.pending(false, { mode = "n", own = 60000 }))
    assert.is_nil(shared.pending(false, { mode = "n", own = 60000 }))
  end)

  it("never comes when the others woke while she wrote", function()
    another_tab("rest")
    assert.is_nil(shared.pending(false, { mode = "i", own = 60000 }))
    another_tab("awake")
    assert.is_nil(shared.pending(false, { mode = "n", own = 60000 }))
  end)
end)
