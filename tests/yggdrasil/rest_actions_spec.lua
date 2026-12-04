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
  it("centers every line outside the grace menu", function()
    for _, line in ipairs(actions.layout(120, 40, "Raya Lucaria")) do
      local width = vim.fn.strdisplaywidth(line.text)
      if
        not vim.tbl_contains(
          require("yggdrasil.franchise").current().words.grace_menu,
          vim.trim(line.text:gsub("^◈ ", ""))
        )
      then
        assert.is_true(math.abs((line.col + width / 2) - 60) <= 1, line.text)
      end
    end
  end)

  it("lines Melina's grace menu up on the left, with the first entry lit", function()
    local menu = vim.tbl_filter(function(line)
      return line.text:find("Pass Time", 1, true) or line.text:find("Level Up", 1, true)
    end, actions.layout(120, 40, "Raya Lucaria"))
    assert.equal(2, #menu)
    assert.equal(menu[1].col, menu[2].col)
    assert.equal("YggRestTitle", menu[1].group)
    assert.equal("YggRestSub", menu[2].group)
  end)

  it("names the region you are resting in", function()
    local texts = vim.tbl_map(function(line)
      return line.text
    end, actions.layout(120, 40, "Caelid"))
    assert.is_true(vim.tbl_contains(texts, "Caelid"))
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

describe("layout in a safe room", function()
  before_each(function()
    vim.g.yggdrasil_franchise = "resident_evil"
  end)
  after_each(function()
    vim.g.yggdrasil_franchise = "elden_ring"
  end)

  it("asks Jill about the ink ribbon on a typed line", function()
    local lines = actions.layout(100, 40, "Spencer Mansion", { style = "typewriter", ribbons = 3 })
    local typed = vim.tbl_filter(function(line)
      return line.typed
    end, lines)
    assert.equal("Will you use an Ink Ribbon?", typed[1].text)
  end)

  it("counts the ribbons used this run", function()
    local lines = actions.layout(100, 40, "Spencer Mansion", { style = "typewriter", ribbons = 3 })
    assert.is_truthy(vim.tbl_contains(
      vim.tbl_map(function(line)
        return line.text
      end, lines),
      "Ink Ribbons ×3"
    ))
  end)
end)

describe("golden hour", function()
  it("rests under the heart in the afternoon sun", function()
    local layout = actions.layout(120, 40, "Westview", { style = "golden_hour" })
    assert.is_truthy(layout[3].text:find("󰋑", 1, true))
  end)

  it("hangs an intermission card whose sides line up while Inde naps", function()
    local layout = actions.layout(120, 40, "Westview", { style = "golden_hour" })
    local card = vim.list_slice(layout, 1, 9)
    for _, line in ipairs(card) do
      assert.equal(vim.fn.strdisplaywidth(card[1].text), vim.fn.strdisplaywidth(line.text))
      assert.equal(card[1].col, line.col)
    end
  end)
end)

describe("sun_spans", function()
  it("never lets the sun spill past the screen", function()
    for _, span in ipairs(actions.sun_spans(80, 24, 6000)) do
      assert.is_true(span.from >= 0 and span.to <= 80 and span.from < span.to)
    end
  end)

  it("keeps every blind in the shade while Claire naps", function()
    for _, span in ipairs(actions.sun_spans(120, 40, 0)) do
      assert.are_not.equal(actions.SUN.slat - 1, span.row % actions.SUN.slat)
    end
  end)

  it("leans the light like a low sun", function()
    local spans = actions.sun_spans(200, 40, 0)
    assert.is_true(spans[#spans].from > spans[1].from)
  end)

  it("sways as the afternoon goes by", function()
    local before = actions.sun_spans(200, 40, 0)[1].from
    local later = actions.sun_spans(200, 40, actions.SUN.sway_ms / 4)[1].from
    assert.are_not.equal(before, later)
  end)
end)
