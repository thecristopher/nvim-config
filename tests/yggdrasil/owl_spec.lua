local owl = require("yggdrasil.voice.owl")
local api = vim.api

describe("owl motion preview", function()
  it("closes and reopens the lids before a later double blink", function()
    for _, ms in ipairs({ 850, 3950, 4300 }) do
      local phases = {}
      for offset = 0, 200, 50 do
        phases[#phases + 1] = owl.pose(ms + offset)
      end
      assert.same({ 2, 3, 3, 2, 1 }, phases)
    end
  end)

  it("keeps the feet still while the collar rises", function()
    local resting = owl.rows(1, 0)
    for breath = 1, 2 do
      local rows = owl.rows(1, breath)
      assert.equal(26, #rows)
      assert.equal(resting[24], rows[24])
      assert.equal(resting[10], rows[9])
      for _, row in ipairs(rows) do
        assert.equal(28, #row)
      end
    end
  end)

  it("reuses the same thirteen lines and rests after two breaths", function()
    local buf = api.nvim_create_buf(false, true)
    api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ "  " }, 13))
    local render = owl.renderer(buf)
    assert.is_true(render(0))
    assert.is_true(render(950))
    assert.is_false(render(7200))
    assert.equal(
      13,
      #api.nvim_buf_get_extmarks(buf, api.nvim_create_namespace("YggOwl"), 0, -1, {})
    )
    api.nvim_buf_delete(buf, { force = true })
  end)
end)
