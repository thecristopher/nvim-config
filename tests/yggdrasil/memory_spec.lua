local campaign = require("yggdrasil.campaign.store")

local function wait(what, done)
  assert.is_true(vim.wait(8000, done, 10), what)
end

describe("what the editor remembers", function()
  local state, folder, opened

  -- each one is an editor with a copy of its own over the same database
  local function editor()
    package.loaded["yggdrasil.memory"] = nil
    local memory = require("yggdrasil.memory")
    table.insert(opened, memory)
    return memory
  end

  local function refreshed(memory)
    local done
    memory.refresh(function()
      done = true
    end)
    wait("the answer", function()
      return done
    end)
    return memory
  end

  local function settled()
    campaign.drain()
  end

  before_each(function()
    state, folder, opened = vim.env.XDG_STATE_HOME, vim.fn.tempname(), {}
    vim.env.XDG_STATE_HOME = folder
    vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  end)
  after_each(function()
    settled()
    pcall(vim.api.nvim_del_augroup_by_name, "yggdrasil_memory")
    package.loaded["yggdrasil.memory"] = nil
    vim.env.XDG_STATE_HOME = state
    vim.fn.delete(folder, "rf")
  end)

  it("is there at once, and in the next editor", function()
    local memory = editor()
    memory.put("draft", "commit-1", { "Promise Malenia a dance" })
    assert.same({ "Promise Malenia a dance" }, memory.get("draft", "commit-1"))
    settled()
    assert.same({ ["commit-1"] = { "Promise Malenia a dance" } }, refreshed(editor()).all("draft"))
  end)

  it("never hands out its own copy", function()
    local memory = editor()
    memory.put("draft", "commit-1", { "roses" })
    memory.get("draft", "commit-1")[1] = "thorns"
    assert.same({ "roses" }, memory.get("draft", "commit-1"))
  end)

  it("lets one editor claim a quest when two try", function()
    local claire, inde = editor(), editor()
    claire.put("quest", "HAL-1", { stage = "review" })
    settled()
    refreshed(inde)
    local won = {}
    for name, memory in pairs({ claire = claire, inde = inde }) do
      memory.update("quest", "HAL-1", function(record)
        if not record or record.stage ~= "review" then
          return false
        end
        record.stage, record.by = "qa", name
        return record
      end, function(record)
        if record then
          table.insert(won, name)
        end
      end)
    end
    settled()
    assert.equal(1, #won)
    assert.equal(won[1], refreshed(editor()).get("quest", "HAL-1").by)
  end)

  it("applies a change again over what another editor wrote first", function()
    local claire, inde = editor(), editor()
    claire.put("quest", "HAL-1", { stage = "implement" })
    settled()
    refreshed(inde)
    for memory, field in pairs({ [claire] = "ring", [inde] = "roses" }) do
      memory.update("quest", "HAL-1", function(record)
        record[field] = true
        return record
      end)
    end
    settled()
    assert.same(
      { stage = "implement", ring = true, roses = true },
      refreshed(editor()).get("quest", "HAL-1")
    )
  end)

  it("saves fast writing in a few trips and keeps the last word", function()
    local memory, request, trips = editor(), campaign.request, 0
    rawset(campaign, "request", function(...)
      trips = trips + 1
      return request(...)
    end)
    for word = 1, 40 do
      memory.put("draft", "commit-1", { "love " .. word })
    end
    settled()
    rawset(campaign, "request", request)
    assert.is_true(trips <= 3, tostring(trips))
    assert.same({ "love 40" }, refreshed(editor()).get("draft", "commit-1"))
  end)

  it("takes back a change the database refused", function()
    local memory, told = editor(), false
    local notify = vim.notify
    vim.notify = function() end
    memory.update("draft", "commit-1", function()
      return { ("x"):rep(600 * 1024) }
    end, function(value)
      told = value == nil
    end)
    wait("the refusal", function()
      return told
    end)
    vim.notify = notify
    assert.is_nil(memory.get("draft", "commit-1"))
  end)

  it("keeps a change while the database is busy and saves it later", function()
    local memory, request, busy = editor(), campaign.request, 1
    local notify = vim.notify
    vim.notify = function() end
    rawset(campaign, "request", function(root, args, done, fail)
      if busy > 0 then
        busy = busy - 1
        assert.equal(campaign.RETRYING, fail(true))
        return
      end
      busy = busy - 1
      return request(root, args, done, fail)
    end)
    memory.put("draft", "commit-1", { "Promise Inde a dance" })
    assert.same({ "Promise Inde a dance" }, memory.get("draft", "commit-1"))
    wait("the second try", function()
      return busy < 0
    end)
    settled()
    rawset(campaign, "request", request)
    vim.notify = notify
    assert.same({ "Promise Inde a dance" }, refreshed(editor()).get("draft", "commit-1"))
  end)

  it("moves the old files once and lets them go", function()
    local home = vim.fn.stdpath("state")
    vim.fn.mkdir(home .. "/yggdrasil/drafts", "p")
    vim.fn.writefile({ '{"HAL-1":{"stage":"review","at":7}}' }, home .. "/yggdrasil_quests.json")
    vim.fn.writefile({ '{"741":9}' }, home .. "/yggdrasil_queue_dismissed.json")
    vim.fn.writefile({ "A vow", "", "kept" }, home .. "/yggdrasil/drafts/pr-abc.md")
    local memory = editor()
    memory.setup()
    wait("the move", function()
      return memory.get("quest", "HAL-1") ~= nil
    end)
    assert.same({ stage = "review", at = 7 }, memory.get("quest", "HAL-1"))
    assert.equal(9, memory.get("dismissed", "741"))
    assert.same({ "A vow", "", "kept" }, memory.get("draft", "pr-abc"))
    assert.same({ "yggdrasil" }, vim.fn.readdir(home))
    assert.equal(0, vim.fn.isdirectory(home .. "/yggdrasil/drafts"))
  end)

  it("keeps the old files when the database cannot take them", function()
    local file = vim.fn.stdpath("state") .. "/yggdrasil_quests.json"
    vim.fn.writefile({ '{"HAL-1":{"stage":"review","at":7}}' }, file)
    local done
    require("yggdrasil.memory.legacy").move(function(_, _, fail)
      fail()
    end, function()
      done = true
    end)
    assert.is_true(done)
    assert.equal(1, vim.fn.filereadable(file))
  end)

  it("gives each thing its time", function()
    local days = require("yggdrasil.memory.spaces").days
    assert.equal(30, days("draft", {}))
    assert.equal(7, days("dismissed", 1))
    assert.equal(30, days("quest", { stage = "analyze" }))
    assert.is_nil(days("quest", { stage = "review" }))
  end)
end)
