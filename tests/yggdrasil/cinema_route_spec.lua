local route = require("yggdrasil.cinema.actions.route")

describe("the Git chapter heading", function()
  it("moves from one station to the next without crossing the frame", function()
    for width = 48, 78 do
      for step = 1, 3 do
        local last = 0
        for frame = 0, 30 do
          local state = route.frame(step, width, frame / 30)
          assert.is_true(state.light >= last and state.light < width)
          assert.is_true(state.blend >= 0 and state.blend <= 100)
          last = state.light
        end
        local final = route.frame(step, width, 1)
        assert.equals(final.stops[step].col, last)
        assert.equals(100, final.blend)
        for _, stop in ipairs(final.stops) do
          assert.is_true(stop.left >= 0 and stop.left + #stop.label <= width)
        end
      end
    end
  end)

  it("keeps the base visible beside a long branch with wide glyphs", function()
    local label = route.caption("feature/エルデンリング/haligtree", "main", 24)
    assert.is_true(vim.fn.strdisplaywidth(label) <= 24)
    assert.is_truthy(label:match("… → main$"))
    assert.equals("malenia", route.caption("malenia", nil, 24))
  end)

  it("leaves the same window and buffer in place with motion off", function()
    local motion = vim.g.yggdrasil_motion
    vim.g.yggdrasil_motion = false
    local before = vim.api.nvim_list_wins()
    local buf = vim.api.nvim_get_current_buf()
    require("yggdrasil.cinema.route").show(2, "claire")
    vim.g.yggdrasil_motion = motion
    assert.same(before, vim.api.nvim_list_wins())
    assert.equals(buf, vim.api.nvim_get_current_buf())
  end)
end)
