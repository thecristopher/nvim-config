-- Several Claudes in one editor, fed through the same door their hooks use.
local quest = require("yggdrasil.quest.actions")

describe("Claude sessions", function()
  local summon, tab, panel, buf, own_buffer, quiet_ms, warm_ms

  before_each(function()
    for name in pairs(package.loaded) do
      if name:match("^yggdrasil%.summon") then
        package.loaded[name] = nil
      end
    end
    package.loaded["yggdrasil.voice"] = { say = function() end, witness = function() end }
    panel = require("yggdrasil.claude_panel")
    tab = require("yggdrasil.claude_panel.tab")
    buf = vim.api.nvim_create_buf(false, true)
    own_buffer = panel.buffer
    rawset(panel, "buffer", function()
      return buf
    end)
    quiet_ms, warm_ms = quest.QUIET_MS, quest.WARM_UP_MS
    summon = require("yggdrasil.summon")
    summon.setup()
  end)

  after_each(function()
    rawset(panel, "buffer", own_buffer)
    quest.QUIET_MS, quest.WARM_UP_MS = quiet_ms, warm_ms
    package.loaded["yggdrasil.voice"] = nil
    vim.api.nvim_del_augroup_by_name("yggdrasil_summon")
  end)

  local function hear(event)
    summon.receive(event)
    vim.wait(20, function()
      return false
    end)
  end

  local function claire(hook, extra)
    hear(vim.tbl_extend("force", { hook = hook, session = "claire", place = "panel" }, extra or {}))
  end

  local function malenia(hook, extra)
    local event = { hook = hook, session = "malenia", place = "tab:HAL-1" }
    hear(vim.tbl_extend("force", event, extra or {}))
  end

  it("keeps Claire's panel at work when Malenia's tab finishes", function()
    claire("UserPromptSubmit")
    malenia("UserPromptSubmit")
    malenia("Stop")
    assert.equal("thinking", summon.state().phase)
  end)

  it("shows the panel's cost, not the tab's", function()
    claire("Status", { cost = 1 })
    malenia("Status", { cost = 9 })
    assert.equal(1, summon.state().status.cost)
  end)

  it("still counts every turn of the day", function()
    local file = vim.fn.stdpath("state") .. "/yggdrasil_claude_day.json"
    os.remove(file)
    claire("UserPromptSubmit")
    malenia("UserPromptSubmit")
    claire("Stop")
    malenia("Stop")
    assert.equal(2, vim.json.decode(vim.fn.readfile(file)[1]).turns)
  end)

  it("sends Inde to the tab whose Claude waits", function()
    local focused
    local focus = tab.focus
    rawset(tab, "focus", function(id)
      focused = id
      return true
    end)
    claire("UserPromptSubmit")
    malenia("PermissionRequest", { tool = "Bash" })
    require("yggdrasil.summon.alert").answer()
    rawset(tab, "focus", focus)
    assert.equal("HAL-1", focused)
  end)

  it("rests when Claude's terminal stands still after Esc", function()
    quest.QUIET_MS, quest.WARM_UP_MS = 0, 0
    claire("UserPromptSubmit")
    assert.equal("thinking", summon.state().phase)
    assert.is_true(vim.wait(3000, function()
      return summon.state().phase == "idle"
    end, 20))
  end)

  it("keeps waiting for an answer while its terminal stands still", function()
    quest.QUIET_MS, quest.WARM_UP_MS = 0, 0
    claire("PermissionRequest", { tool = "Bash" })
    vim.wait(1200, function()
      return false
    end)
    assert.equal("waiting", summon.state().phase)
  end)

  it("rests when Claude says goodbye", function()
    claire("UserPromptSubmit")
    claire("SessionEnd")
    assert.equal("idle", summon.state().phase)
  end)

  it("rests when Claude's terminal closes without a word", function()
    claire("UserPromptSubmit")
    vim.api.nvim_buf_delete(buf, { force = true })
    vim.wait(50, function()
      return summon.state().phase == "idle"
    end)
    assert.equal("idle", summon.state().phase)
  end)
end)
