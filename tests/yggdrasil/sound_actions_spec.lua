--# selene: allow(shadowing)
local actions = require("yggdrasil.sound.actions")

local files = { "died.wav", "died_2.mp3", "door.aiff", "notes.txt", "died_story.wav" }

describe("candidates", function()
  it("finds the event and its numbered variants", function()
    local found = actions.candidates(files, "died")
    table.sort(found)
    assert.same({ "died.wav", "died_2.mp3" }, found)
  end)

  it("ignores files that are not audio", function()
    assert.same({}, actions.candidates({ "title.txt" }, "title"))
  end)
end)

describe("pick", function()
  it("plays the door Jill pushes open", function()
    assert.equal(
      "door.aiff",
      actions.pick(files, "door", function()
        return 1
      end)
    )
  end)

  it("stays quiet for an event without a file", function()
    assert.is_nil(actions.pick(files, "merchant", function()
      return 1
    end))
  end)

  it("never plays the same variant of Malenia's death twice in a row", function()
    local first = function()
      return 1
    end
    assert.equal("died_2.mp3", actions.pick(files, "died", first, "died.wav"))
    assert.equal("died.wav", actions.pick(files, "died", first, "died_2.mp3"))
  end)

  it("replays the only door Claire has, there is nothing else to pick", function()
    assert.equal(
      "door.aiff",
      actions.pick(files, "door", function()
        return 1
      end, "door.aiff")
    )
  end)
end)

describe("channel", function()
  it("keeps every inventory sound on the HUD's channel", function()
    assert.equal("hud", actions.channel("hud_move"))
    assert.equal("moment", actions.channel("felled"))
  end)

  it("keeps Claire's tab and page turns on the inventory's own channel", function()
    for _, event in ipairs({ "hud_tab", "hud_page", "hud_menu", "hud_check", "hud_combine" }) do
      assert.equal("hud", actions.channel(event))
    end
  end)

  it("plays Malenia's saves among the moments", function()
    assert.equal("moment", actions.channel("save"))
  end)
end)

describe("arbitrate", function()
  it("plays Inde's banner when nothing else is sounding", function()
    assert.same({ true, false }, { actions.arbitrate("felled", nil) })
  end)

  it("cuts the last tick when Claire moves through the inventory again", function()
    assert.same({ true, true }, { actions.arbitrate("hud_move", "hud_select") })
  end)

  it("lets Malenia's death cut a boss theme short", function()
    assert.same({ true, true }, { actions.arbitrate("died", "boss") })
  end)

  it("keeps a zone chime quiet while Malenia is being felled", function()
    assert.same({ false, false }, { actions.arbitrate("zone", "felled") })
  end)

  it("lets a moment replace another of the same weight", function()
    assert.same({ true, true }, { actions.arbitrate("great", "felled") })
  end)

  it("lets the stamp on Inde's pushed love letter cut a yank short", function()
    assert.same({ true, true }, { actions.arbitrate("pushed", "yank") })
  end)

  it("keeps a yank quiet while the APPROVED stamp lands", function()
    assert.same({ false, false }, { actions.arbitrate("yank", "pushed") })
  end)
end)

describe("EVENTS", function()
  it("lists the phantom Malenia summons beside Inde", function()
    assert.is_true(vim.tbl_contains(actions.EVENTS, "phantom"))
  end)

  it("lists the zone Claire discovers on their date", function()
    assert.is_true(vim.tbl_contains(actions.EVENTS, "zone"))
  end)

  it("lists the continue that brings Malenia back to Inde's repo", function()
    assert.is_true(vim.tbl_contains(actions.EVENTS, "continue"))
  end)

  it("lists every inventory sound Claire hears while packing Inde's gift", function()
    for _, event in ipairs({ "hud_open", "hud_close", "hud_move", "hud_select", "hud_back" }) do
      assert.is_true(vim.tbl_contains(actions.EVENTS, event))
    end
  end)

  it("lists what Claire does at the desk: saving, yanking and the git chores", function()
    for _, event in ipairs({ "save", "yank", "branch", "pulled", "pushed", "stash", "unstash" }) do
      assert.is_true(vim.tbl_contains(actions.EVENTS, event))
    end
  end)

  it("gives the journey a sound for every moment that announces itself", function()
    local present = vim.fn.readdir(vim.fn.getcwd() .. "/sounds/elizabeth")
    local moments =
      { "title", "portal", "fog", "door", "rest", "boss", "felled", "great", "died", "grace" }
    vim.list_extend(moments, { "cleansed", "region", "zone", "summon", "trophy", "welcome" })
    vim.list_extend(moments, { "hud_open", "hud_close", "hud_move", "hud_select", "hud_back" })
    for _, event in ipairs(moments) do
      assert.is_true(#actions.candidates(present, event) > 0, event .. " has no file")
    end
  end)
end)

describe("debounce_ms", function()
  it("keeps up with Claire flipping through the inventory", function()
    assert.equal(60, actions.debounce_ms("hud_move"))
  end)

  it("lets Malenia's death toll only once", function()
    assert.equal(400, actions.debounce_ms("died"))
  end)
end)

describe("first_available", function()
  local files = { "summon.wav", "hud_open.wav", "grace.wav" }

  it("rings the bell when Malenia's folder has one", function()
    assert.equal("summon", actions.first_available(files, { "summon", "hud_open" }))
  end)

  it("falls back to the next event Claire's folder does have", function()
    assert.equal("hud_open", actions.first_available({ "hud_open.wav" }, { "summon", "hud_open" }))
  end)

  it("stays quiet when no event has a file", function()
    assert.is_nil(actions.first_available({ "grace.wav" }, { "summon", "hud_open" }))
  end)
end)

describe("command", function()
  it("plays every sound below full volume so nothing startles", function()
    assert.is_true(actions.VOLUME > 0 and actions.VOLUME < 1)
  end)

  it("uses afplay on macOS", function()
    local function only_afplay(name)
      return name == "afplay"
    end
    assert.same(
      { "afplay", "-v", tostring(actions.VOLUME), "/love/inde.wav" },
      actions.command("/love/inde.wav", only_afplay)
    )
  end)

  it("falls back to ffplay with no window", function()
    local function only_ffplay(name)
      return name == "ffplay"
    end
    assert.equal("ffplay", actions.command("/love/inde.wav", only_ffplay)[1])
  end)

  it("admits when nothing can play it", function()
    assert.is_nil(actions.command("/love/inde.wav", function()
      return false
    end))
  end)
end)

describe("player_line", function()
  it("asks the resident player for Jill's door on the moments' channel", function()
    assert.are.equal(
      "play moment 7 0.6 /sounds/elizabeth/shutter.wav\n",
      actions.player_line("moment", 7, "/sounds/elizabeth/shutter.wav")
    )
  end)
end)

describe("finished", function()
  it("reads every sound the player says is over, even two in one chunk", function()
    assert.are.same(
      { { channel = "hud", token = "3" }, { channel = "moment", token = "4" } },
      actions.finished("done hud 3\ndone moment 4\n")
    )
  end)

  it("ignores anything else the player prints", function()
    assert.are.same({}, actions.finished("warming up\n"))
  end)
end)

describe("needs_build", function()
  it("builds the player the first time Claire opens nvim", function()
    assert.is_true(actions.needs_build(100, nil))
  end)

  it("builds it again after its source changed", function()
    assert.is_true(actions.needs_build(200, 100))
  end)

  it("keeps the build that is newer than its source", function()
    assert.is_false(actions.needs_build(100, 200))
  end)
end)

describe("holds_voice", function()
  local function alive()
    return true
  end
  local function gone()
    return false
  end

  it("lets the nvim Claire used last speak", function()
    assert.is_true(actions.holds_voice(4242, 4242, alive))
  end)

  it("keeps Malenia's nvim quiet while Claire's is the one in use", function()
    assert.is_false(actions.holds_voice(4242, 1313, alive))
  end)

  it("lets Inde's nvim speak once the one used last is closed", function()
    assert.is_true(actions.holds_voice(4242, 1313, gone))
  end)

  it("lets anyone speak before any nvim claimed the voice", function()
    assert.is_true(actions.holds_voice(nil, 1313, alive))
  end)
end)

describe("proves_use", function()
  it("takes a key Inde typed as proof", function()
    assert.is_true(actions.proves_use("j"))
    assert.is_true(actions.proves_use("<LeftMouse>"))
  end)

  it("ignores a key a plugin fed with nothing typed", function()
    assert.is_false(actions.proves_use(""))
  end)

  it("ignores the wheel and a hover over Malenia's split", function()
    assert.is_false(actions.proves_use("<ScrollWheelDown>"))
    assert.is_false(actions.proves_use("<C-ScrollWheelUp>"))
    assert.is_false(actions.proves_use("<MouseMove>"))
  end)
end)

describe("places", function()
  it("looks in Malenia's world before the sounds every world shares", function()
    assert.same({ "/s/worlds/limgrave", "/s" }, actions.places("/s", "limgrave"))
  end)

  it("leaves the worlds out while Claire still has none", function()
    assert.same({ "/s" }, actions.places("/s", nil))
  end)
end)

describe("the music of the worlds", function()
  local folder = vim.fn.getcwd() .. "/sounds/elizabeth"

  it("gives every world Inde can visit its own opening and its own rest", function()
    local lore = require("yggdrasil.franchise.lore.elizabeth")
    for _, region in ipairs(require("yggdrasil.franchise.universe").open_regions(lore)) do
      local files = require("yggdrasil.utils").list_dir(actions.places(folder, region.name)[1])
      for _, event in ipairs({ "title", "rest" }) do
        assert.equal(1, #actions.candidates(files, event), region.name .. " has no " .. event)
      end
    end
  end)
end)
