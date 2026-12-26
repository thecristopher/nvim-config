local history = require("yggdrasil.music.actions.history")

local function song(title, artist)
  return { title = title, artist = artist }
end

describe("counted", function()
  local theme = { title = "Aerith's Theme", artist = "Uematsu", duration = 200 }

  it("knows the play another editor counted", function()
    local store = history.record({}, "2026", "song", theme, 1000)
    assert.is_true(history.counted(store, "2026", "song", theme, 1100))
  end)

  it("counts Inde's song again once that play is over", function()
    local store = history.record({}, "2026", "song", theme, 1000)
    assert.is_false(history.counted(store, "2026", "song", theme, 1300))
  end)

  it("counts it again after another song", function()
    local store = history.record({}, "2026", "song", theme, 1000)
    store = history.record(store, "2026", "other", theme, 1050)
    assert.is_false(history.counted(store, "2026", "song", theme, 1100))
  end)
end)

describe("record", function()
  it("counts every time Claire and Inde put their song on", function()
    local store = {}
    history.record(store, "2026", "the cure|lovesong", song("Lovesong", "The Cure"))
    history.record(store, "2026", "the cure|lovesong", song("Lovesong", "The Cure"))
    assert.equal(2, store["2026"]["the cure|lovesong"].plays)
  end)

  it("keeps each year's plays apart", function()
    local store = history.record({}, "2025", "a|b", song("B", "A"))
    history.record(store, "2026", "a|b", song("B", "A"))
    assert.equal(1, store["2025"]["a|b"].plays)
    assert.equal(1, store["2026"]["a|b"].plays)
  end)
end)

describe("top", function()
  it("finds the song Malenia played the most that year", function()
    local store = {
      ["2026"] = {
        ["a|one"] = { title = "One", artist = "A", plays = 3 },
        ["b|two"] = { title = "Two", artist = "B", plays = 9 },
      },
    }
    assert.same({ title = "Two", artist = "B", plays = 9 }, history.top(store, "2026"))
  end)

  it("has no song for a silent year", function()
    assert.is_nil(history.top({}, "2026"))
  end)
end)

describe("listening history", function()
  it("keeps favorites from last year, with plays from this year only", function()
    local saved = { first = song("A", ""), other = song("C", "") }
    local year = {}
    history.record(year, "2026", "first", saved.first, 10)
    history.record(year, "2026", "second", song("B", ""), 12)
    local recent = history.rows(year["2026"], saved, false)
    assert.equal("B", recent[1].label)
    assert.is_true(recent[2].favorite)
    local favorites = history.rows(year["2026"], saved, true)
    assert.equal("C", favorites[2].label)
    assert.equal(0, favorites[2].plays)
  end)
end)
