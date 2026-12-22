local actions = require("yggdrasil.cinema.actions.sendoff")

local tree = { columns = 100, lines = 40, words_row = 34 }
local tones = { title = "#FFFFFF", caption = "#AAAAAA" }
local letter = { title = "Add Inde's anniversary playlist", caption = "PR #14" }

local function words(elapsed)
  return actions.words(tree, elapsed, letter, tones)
end

describe("blend", function()
  it("starts and ends on Claire's code and hides it in between", function()
    assert.equal(100, actions.blend(0))
    assert.equal(0, actions.blend(actions.TIMES.enter.to))
    assert.equal(0, actions.blend(actions.TIMES.leave.from))
    assert.equal(100, actions.blend(actions.DURATION))
  end)

  it("hides all of it by the time the draft closes", function()
    assert.equal(0, actions.blend(actions.COVERED * actions.DURATION))
  end)
end)

describe("words", function()
  it("waits for the world before it names Inde's PR", function()
    assert.is_nil(words(actions.TIMES.words.from))
    local shown = assert(words(3000))
    assert.equal(letter.title, shown[1].text)
    assert.equal(letter.caption, shown[2].text)
    assert.equal(1, shown[1].alpha)
  end)

  it("is gone when the scene ends", function()
    assert.is_nil(words(actions.DURATION))
  end)

  it("cuts a love letter longer than Malenia's screen", function()
    local long = { title = ("love "):rep(60), caption = "" }
    local shown = assert(actions.words(tree, 3000, long, tones))
    assert.is_true(vim.fn.strdisplaywidth(shown[1].text) <= tree.columns)
  end)
end)

describe("may_play", function()
  local function here(changes)
    local free = { enabled = true, banners = true, watching = true, focused = true, busy = false }
    return actions.may_play(vim.tbl_extend("force", free, changes))
  end

  it("plays while Claire still looks at her draft", function()
    assert.is_true(here({}))
  end)

  it("leaves her alone once she went back to the code or to another app", function()
    assert.is_false(here({ watching = false }))
    assert.is_false(here({ focused = false }))
  end)

  it("stays quiet with its switches off or a travel on screen", function()
    assert.is_false(here({ enabled = false }))
    assert.is_false(here({ banners = false }))
    assert.is_false(here({ busy = true }))
  end)
end)
