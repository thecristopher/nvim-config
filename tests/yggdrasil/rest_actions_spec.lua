local actions = require("yggdrasil.rest.actions")

local function idle(overrides)
  return vim.tbl_extend(
    "force",
    { idle = actions.DEFAULT_AFTER_MS, mode = "n", enabled = true, resting = false },
    overrides or {}
  )
end

describe("should_rest", function()
  it("rests after a long idle in normal mode", function()
    assert.is_true(actions.should_rest(idle()))
  end)

  it("stays awake while Melina is still typing in insert mode", function()
    assert.is_false(actions.should_rest(idle({ mode = "i" })))
  end)

  it("stays awake before the threshold", function()
    assert.is_false(actions.should_rest(idle({ idle = 1000 })))
  end)

  it("honors a custom threshold", function()
    assert.is_true(actions.should_rest(idle({ idle = 2000, after = 1000 })))
  end)

  it("never rests twice at once", function()
    assert.is_false(actions.should_rest(idle({ resting = true })))
  end)

  it("never rests when motion is off", function()
    assert.is_false(actions.should_rest(idle({ enabled = false })))
  end)
end)

describe("parse_probe", function()
  it("reads Ghostty in front while Claire writes Inde a love note", function()
    assert.same(
      { front = true, key_idle = 4866 },
      actions.parse_probe("com.mitchellh.ghostty 4.866277916\n")
    )
  end)

  it("knows another app took the front", function()
    assert.is_false(actions.parse_probe("com.google.Chrome 1.5\n").front)
  end)

  it("gives nothing when the probe failed", function()
    assert.is_nil(actions.parse_probe(""))
  end)
end)

describe("wakes", function()
  it("wakes for a key Malenia types", function()
    assert.is_true(actions.wakes("j"))
    assert.is_true(actions.wakes("<Esc>"))
  end)

  it("keeps resting while the mouse moves, clicks or scrolls", function()
    for _, key in ipairs({
      "<MouseMove>",
      "<LeftMouse>",
      "<2-LeftMouse>",
      "<LeftDrag>",
      "<LeftRelease>",
      "<ScrollWheelDown>",
      "<C-RightMouse>",
    }) do
      assert.is_false(actions.wakes(key), key)
    end
  end)

  it("keeps resting for a key a plugin fed", function()
    assert.is_false(actions.wakes(""))
  end)
end)

describe("ghostty_active_at", function()
  it("takes the last input anywhere while Ghostty is in front", function()
    assert.equal(7000, actions.ghostty_active_at({ front = true, key_idle = 3000 }, nil, 10000))
  end)

  it("keeps the last moment while Malenia reads her playlist in another app", function()
    assert.equal(7000, actions.ghostty_active_at({ front = false, key_idle = 0 }, 7000, 60000))
  end)

  it("starts counting at the first probe when Ghostty is behind", function()
    assert.equal(60000, actions.ghostty_active_at({ front = false, key_idle = 0 }, nil, 60000))
  end)
end)

describe("a probe after a long silence", function()
  it("counts from now when Inde left Ghostty and nobody saw when", function()
    local behind = { front = false, key_idle = 0 }
    assert.equal(900000, actions.ghostty_active_at(behind, 7000, 900000, 600000))
  end)

  it("keeps the last key when the one before saw Ghostty a moment ago", function()
    local behind = { front = false, key_idle = 0 }
    assert.equal(7000, actions.ghostty_active_at(behind, 7000, 900000, 5000))
  end)
end)

describe("asks", function()
  local after = 300000

  it("starts no process while Claire types", function()
    assert.is_false(actions.asks(2000, nil, after))
    assert.is_false(actions.asks(200000, 290000, after))
  end)

  it("asks in time once the rest is near", function()
    assert.is_true(actions.asks(290000, nil, after))
  end)

  it("lets a tab nobody uses wait while Ghostty saw a key not long ago", function()
    assert.is_false(actions.asks(9000000, 2000, after))
    assert.is_true(actions.asks(9000000, 290000, after))
  end)
end)

describe("may_follow", function()
  it("never covers Malenia's letter in insert or in a terminal", function()
    for _, mode in ipairs({ "i", "t", "c", "v" }) do
      assert.is_false(actions.may_follow({ mode = mode, own = 900000, since = 10 }), mode)
    end
  end)

  it("follows in normal mode when nobody typed here since", function()
    assert.is_true(actions.may_follow({ mode = "n", own = 5000, since = 1000 }))
  end)

  it("waits for hands that just typed here", function()
    assert.is_false(actions.may_follow({ mode = "n", own = 1000, since = 60000 }))
    assert.is_true(actions.may_follow({ mode = "n", own = 40000, since = 60000 }))
  end)
end)

describe("idle", function()
  it("takes Ghostty's idle while Claire types in another tab", function()
    assert.equal(2000, actions.idle(400000, 2000))
  end)

  it("stays awake right after Inde woke, even when the probe still reports the old idle", function()
    assert.equal(100, actions.idle(100, 400000))
  end)

  it("never rests before the first probe answers", function()
    assert.equal(0, actions.idle(400000, nil))
  end)
end)

describe("parse_shared", function()
  it("reads the rest Claire left in another tab", function()
    assert.same({ resting = true, at = 1700 }, actions.parse_shared("rest 1700"))
  end)

  it("reads a tab that woke", function()
    assert.same(
      { resting = false, at = 1800 },
      actions.parse_shared(actions.format_shared(false, 1800))
    )
  end)

  it("gives nothing for a broken line", function()
    assert.is_nil(actions.parse_shared("dancing 12"))
    assert.is_nil(actions.parse_shared(nil))
  end)
end)

describe("follow", function()
  it("rests when Malenia rested in another tab", function()
    assert.equal("rest", actions.follow({ resting = true, at = 2000 }, 1000, false))
  end)

  it("wakes when Inde woke in another tab", function()
    assert.equal("wake", actions.follow({ resting = false, at = 2000 }, 1000, true))
  end)

  it("ignores a rest left from before this nvim opened", function()
    assert.is_nil(actions.follow({ resting = true, at = 500 }, 1000, false))
  end)

  it("does nothing when this tab already matches", function()
    assert.is_nil(actions.follow({ resting = true, at = 2000 }, 1000, true))
  end)
end)

describe("veil_alpha", function()
  it("starts clear", function()
    assert.equal(0, actions.veil_alpha(0))
  end)

  it("settles at its deepest once the fade ends", function()
    assert.near(actions.DEEPEST_ALPHA, actions.veil_alpha(actions.FADE_MS * 2), 0.0001)
  end)
end)

describe("text_alpha", function()
  it("waits for the dark before the words appear", function()
    assert.equal(0, actions.text_alpha(actions.FADE_MS * 0.4))
  end)
end)

describe("layout", function()
  it("centers every line, the menu as one block", function()
    local words = require("yggdrasil.franchise").current().words
    local widest = 0
    for _, entry in ipairs(words.grace_menu) do
      widest = math.max(widest, vim.fn.strdisplaywidth(entry) + 2)
    end
    for _, line in ipairs(actions.layout(120, 40, "Raya Lucaria")) do
      local menu = vim.tbl_contains(words.grace_menu, vim.fn.strcharpart(line.text, 2))
      local width = menu and widest or vim.fn.strdisplaywidth(line.text)
      assert.is_true(math.abs((line.col + width / 2) - 60) <= 1, line.text)
    end
  end)

  it("names the region you are resting in", function()
    local texts = vim.tbl_map(function(line)
      return line.text
    end, actions.layout(120, 40, "Caelid"))
    assert.is_true(vim.tbl_contains(texts, "Caelid"))
  end)
end)

describe("layout on a short window", function()
  it("never writes past the last row, whatever its height", function()
    for height = 1, 24 do
      for _, line in ipairs(actions.layout(60, height, "Limgrave")) do
        assert.is_true(line.row >= 0 and line.row < height, height .. " rows")
      end
    end
  end)

  it("keeps the mark, the place and how to wake", function()
    local words = require("yggdrasil.franchise").current().words
    local lines = actions.layout(60, 8, "Limgrave")
    assert.equal(3, #lines)
    assert.equal("Limgrave", lines[2].text)
    assert.equal(words.rise, lines[3].text)
  end)
end)

describe("typed", function()
  it("has written nothing before the veil settles", function()
    assert.equal("", (actions.typed("Will you use an Ink Ribbon?", 0)))
  end)

  it("writes one letter per keystroke", function()
    local written = actions.typed("Jill", actions.FADE_MS * 0.5 + actions.TYPE_MS * 2)
    assert.equal("Ji", written)
  end)

  it("finishes the line and says so", function()
    local written, done = actions.typed("Jill", 60000)
    assert.equal("Jill", written)
    assert.is_true(done)
  end)
end)

describe("layout at a typewriter", function()
  it("asks Jill on a typed line, and counts the ribbons used this run", function()
    local words = require("yggdrasil.franchise").current().words
    words.typewriter, words.ink_ribbons = "Will you use an Ink Ribbon?", "Ink Ribbons"
    local lines = actions.layout(100, 40, "Spencer Mansion", { style = "typewriter", ribbons = 3 })
    words.typewriter, words.ink_ribbons = nil, nil
    local typed = vim.tbl_filter(function(line)
      return line.typed
    end, lines)
    assert.equal("Will you use an Ink Ribbon?", typed[1].text)
    assert.is_truthy(vim.iter(lines):find(function(line)
      ---@cast line { text: string } vim.iter in 0.13 drops the element type
      return line.text == "Ink Ribbons ×3"
    end))
  end)
end)
