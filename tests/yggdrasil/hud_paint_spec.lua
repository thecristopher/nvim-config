local paint = require("yggdrasil.hud.paint")
local cache = require("yggdrasil.hud.actions.cache")
local ns = vim.api.nvim_create_namespace("yggdrasil_hud")

describe("incremental HUD", function()
  local state
  before_each(function()
    state = { buf = vim.api.nvim_create_buf(false, true) }
  end)
  after_each(function()
    vim.api.nvim_buf_delete(state.buf, { force = true })
  end)
  it(
    "keeps neighboring extmarks when text changes and skips edits when only colors change",
    function()
      local lines = { "before", "center", "after" }
      local marks = { { 0, 0, 2, "Normal" }, { 1, 0, 2, "Normal" }, { 2, 0, 2, "Normal" } }
      paint.draw(state, lines, marks)
      local function list()
        return vim.api.nvim_buf_get_extmarks(state.buf, ns, 0, -1, {})
      end
      local ids = list()
      local next_lines = { "before", "中央", "after" }
      local changed = { { 0, 0, 2, "Normal" }, { 1, 0, 3, "Normal" }, { 2, 0, 2, "Normal" } }
      paint.draw(state, next_lines, changed)
      assert.same(ids[1], list()[1])
      assert.same(ids[3], list()[3])
      local tick = vim.api.nvim_buf_get_changedtick(state.buf)
      paint.draw(state, next_lines, vim.deepcopy(changed))
      assert.same(tick, vim.api.nvim_buf_get_changedtick(state.buf))
      paint.draw(state, next_lines, { { 0, 0, 2, "Normal" }, { 1, 0, 3, "Title" } })
      assert.same(tick, vim.api.nvim_buf_get_changedtick(state.buf))
      assert.same(2, #list())
      assert.same(ids[1], list()[1])
      assert.is_false(vim.bo[state.buf].modifiable)
    end
  )
  it("resets after resize and recovers from an outside edit", function()
    paint.draw(state, { "before", "after" }, { { 1, 0, 1, "Normal" } })
    paint.draw(state, { "now" }, {})
    assert.same({}, vim.api.nvim_buf_get_extmarks(state.buf, ns, 0, -1, {}))
    vim.bo[state.buf].modifiable = true
    vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, { "other" })
    paint.draw(state, { "now" }, {})
    assert.same({ "now" }, vim.api.nvim_buf_get_lines(state.buf, 0, -1, false))
  end)
end)

describe("portrait cache", function()
  it("keeps recently used frames and respects both budgets", function()
    local frames = cache.new(2, 5)
    frames.set("one", "a")
    frames.set("two", "b")
    assert.equal("a", frames.get("one"))
    frames.set("three", "c")
    assert.is_nil(frames.get("two"))
    frames.set("one", "12345")
    assert.is_nil(frames.get("three"))
    frames.set("huge", "1234567")
    assert.is_nil(frames.get("huge"))
    assert.equal("12345", frames.get("one"))
  end)
end)
