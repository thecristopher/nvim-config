local actions = require("yggdrasil.settings.actions")

describe("is_on", function()
  it("keeps a switch on until Claire sets it to false", function()
    assert.is_true(actions.is_on({}, "drift"))
    assert.is_true(actions.is_on({ yggdrasil_drift = true }, "drift"))
    assert.is_false(actions.is_on({ yggdrasil_drift = false }, "drift"))
  end)
end)

describe("an opt in switch", function()
  it("stays off until Malenia turns it on, and no demo turns it on for her", function()
    assert.is_false(actions.is_on({}, "tree_watch"))
    assert.is_true(actions.is_on({ yggdrasil_tree_watch = true }, "tree_watch"))
    assert.is_nil(actions.PROFILES.demo.switches.tree_watch)
  end)
end)

describe("startup", function()
  it("applies Malenia's saved choices to the switches init.lua left alone", function()
    local values, pinned = actions.startup({ switches = { sound = false, drift = false } }, {})
    assert.same({ sound = false, drift = false }, values)
    assert.same({}, pinned)
  end)

  it("lets init.lua keep the last word on the switches it sets", function()
    local values, pinned = actions.startup(
      { switches = { sound = false } },
      { yggdrasil_sound = true }
    )
    assert.same({}, values)
    assert.same({ sound = true }, pinned)
  end)

  it("lets Claire turn off what this config only seeds, and pins her own false", function()
    local saved = { switches = { ghostty_config = false } }
    local values, pinned = actions.startup(saved, { yggdrasil_ghostty_config = true })
    assert.same({ ghostty_config = false }, values)
    assert.is_nil(pinned.ghostty_config)
    values, pinned = actions.startup({ switches = { ghostty_config = true } }, {
      yggdrasil_ghostty_config = false,
    })
    assert.same({}, values)
    assert.is_true(pinned.ghostty_config)
  end)

  it("ignores names Wesker saved that are not switches", function()
    local values = actions.startup({ switches = { umbrella = false } }, {})
    assert.same({}, values)
  end)
end)

describe("wear and take_off", function()
  local everything_on = {}
  for _, switch in ipairs(actions.SWITCHES) do
    everything_on[switch.name] = true
  end

  it("quiets the sound when Inde wears focus for her anniversary playlist", function()
    local worn = assert(actions.wear({}, "focus", everything_on))
    assert.equal("focus", worn.profile)
    assert.is_false(worn.switches.sound)
    assert.is_true(worn.before.sound)
  end)

  it("brings every switch back as it was when the profile comes off", function()
    local saved = { switches = { drift = false } }
    local current = vim.tbl_extend("force", everything_on, { drift = false })
    local off = actions.take_off(assert(actions.wear(saved, "focus", current)))
    assert.is_nil(off.profile)
    assert.is_nil(off.before)
    assert.is_false(off.switches.drift)
    assert.is_true(off.switches.sound)
  end)

  it("keeps the first profile's before when Claire wears a second one", function()
    local focus = assert(actions.wear({}, "focus", everything_on))
    local now = vim.tbl_extend("force", everything_on, focus.switches)
    local pairing = assert(actions.wear(focus, "pairing", now))
    assert.is_true(pairing.before.sound)
    assert.equal("pairing", pairing.profile)
  end)

  it("refuses a profile nobody wrote", function()
    assert.is_nil(actions.wear({}, "nemesis", everything_on))
  end)
end)

describe("changes", function()
  it("names only the switches that differ from now", function()
    local changed = actions.changes(
      { switches = { sound = false, drift = true } },
      { sound = true, drift = true }
    )
    assert.same({ sound = false }, changed)
  end)
end)

describe("rows", function()
  it("draws every switch once, under its group", function()
    local current = { sound = false }
    local lines, _, switch_at = actions.rows(current, {})
    assert.equal(#actions.SWITCHES, vim.tbl_count(switch_at))
    for row, name in pairs(switch_at) do
      assert.is_truthy(lines[row]:find(name, 1, true))
    end
  end)

  it("promises the next start only for what waits for it, never for the daylight", function()
    local lines, marks, switch_at = actions.rows({ daylight = true, sigils = true }, {})
    for row, name in pairs(switch_at) do
      if name == "daylight" then
        assert.is_nil(lines[row]:find("next start", 1, true))
        -- a group with its own background leaves a dark patch behind the name on the panel
        assert.equal("NormalFloat", marks[row][2][3])
      elseif name == "sigils" then
        assert.is_truthy(lines[row]:find("next start", 1, true))
      end
    end
  end)

  it("tags the switches init.lua pinned for Malenia", function()
    local lines, _, switch_at = actions.rows({ sound = true }, { sound = true })
    for row, name in pairs(switch_at) do
      if name == "sound" then
        assert.is_truthy(lines[row]:find("init.lua", 1, true))
      end
    end
  end)
end)

describe("SWITCHES", function()
  it("puts every switch in a group the panel draws", function()
    for _, switch in ipairs(actions.SWITCHES) do
      assert.is_true(vim.tbl_contains(actions.GROUPS, switch.group), switch.name)
    end
  end)

  it("lists only switches some module reads", function()
    local sources = {}
    for _, path in ipairs(vim.fn.globpath("lua", "**/*.lua", false, true)) do
      if not path:find("yggdrasil/settings", 1, true) then
        table.insert(sources, table.concat(vim.fn.readfile(path), "\n"))
      end
    end
    local all = table.concat(sources, "\n")
    for _, switch in ipairs(actions.SWITCHES) do
      assert.is_truthy(all:find("vim.g." .. actions.var(switch.name), 1, true), switch.name)
    end
  end)

  it("names only real switches in every profile", function()
    for name, profile in pairs(actions.PROFILES) do
      for switch in pairs(profile.switches) do
        assert.is_not_nil(actions.find(switch), name .. ": " .. switch)
      end
    end
  end)
end)

describe("Workspace overlays", function()
  it("restores the original values across profile changes and departure", function()
    local initial = { sound = true, voice = false, motion = true, music = true }
    local changes, before = actions.workspace("focus", initial, {}, { voice = true })
    assert.is_false(changes.sound)
    assert.is_nil(changes.voice)
    local focused = vim.tbl_extend("force", initial, changes)
    changes, before = actions.workspace("battery", focused, before, {})
    assert.is_true(changes.sound)
    assert.is_false(changes.music)
    local battery = vim.tbl_extend("force", focused, changes)
    changes = actions.workspace(nil, battery, before, {})
    assert.is_true(changes.music)
    assert.is_true(changes.motion)
  end)
  it("does not change restart-only settings even with demo", function()
    local changes = actions.workspace("demo", { sigils = false, claude_ui = false }, {}, {})
    assert.is_nil(changes.sigils)
    assert.is_nil(changes.claude_ui)
  end)
end)

describe("Saved workspace profiles", function()
  it("preserves other assignments and ignores arbitrary profile names", function()
    local a, b = ("a"):rep(64), ("b"):rep(64)
    local data = actions.save_workspace({}, a, "focus")
    data = actions.save_workspace(data, b, "battery")
    assert.same({ [a] = "focus", [b] = "battery" }, actions.saved_workspaces(data))
    data = actions.save_workspace(data, a, nil)
    assert.same({ [b] = "battery" }, actions.saved_workspaces(data))
    assert.same(
      {},
      actions.saved_workspaces({ profiles = { [a] = "../../bad", ["/raw/path"] = "focus" } })
    )
  end)
end)
