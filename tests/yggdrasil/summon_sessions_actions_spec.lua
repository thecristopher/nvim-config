local sessions = require("yggdrasil.summon.actions.sessions")

local function session(phase, place, waiting_at)
  return { state = { phase = phase }, place = place, waiting_at = waiting_at }
end

describe("takes_panel", function()
  it("gives the panel to the first Claude heard", function()
    assert.is_true(sessions.takes_panel(nil, { hook = "SessionStart" }))
  end)

  it("never gives it to the Claude in Malenia's tab", function()
    assert.is_false(sessions.takes_panel(nil, { hook = "Status", place = "tab:HAL-1" }))
  end)

  it("keeps it from a Claude that Claire's Claude runs in its shell", function()
    local working = session("running", "panel")
    assert.is_false(sessions.takes_panel(working, { hook = "SessionStart", place = "panel" }))
  end)

  it("follows Claire to the conversation she clears into", function()
    local working = session("thinking", "panel")
    local cleared = { hook = "SessionStart", source = "clear", place = "panel" }
    assert.is_true(sessions.takes_panel(working, cleared))
  end)

  it("keeps it from a Claude in any other terminal", function()
    assert.is_false(sessions.takes_panel(session("idle", "panel"), { hook = "Status" }))
  end)
end)

describe("waiting", function()
  local function nowhere()
    return false
  end

  it("finds the last one that asked", function()
    local all = {
      claire = session("waiting", "panel", 10),
      malenia = session("waiting", "tab:HAL-1", 20),
      inde = session("thinking", "tab:HAL-2", 30),
    }
    assert.equal("tab:HAL-1", assert(sessions.waiting(all, nowhere)).place)
  end)

  it("leaves the one Inde already looks at for the end", function()
    local all = {
      claire = session("waiting", "panel", 10),
      malenia = session("waiting", "tab:HAL-1", 20),
    }
    local found = assert(sessions.waiting(all, function(place)
      return place == "tab:HAL-1"
    end))
    assert.equal("panel", found.place)
  end)

  it("finds nobody when no one asks", function()
    assert.is_nil(sessions.waiting({ claire = session("idle", "panel") }, nowhere))
  end)
end)

describe("tab_of", function()
  it("reads the ticket back from a place", function()
    assert.equal("HAL-1", sessions.tab_of(sessions.tab_place("HAL-1")))
    assert.is_nil(sessions.tab_of("panel"))
    assert.is_nil(sessions.tab_of(nil))
  end)
end)
