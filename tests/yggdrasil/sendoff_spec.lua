-- the scenes of a commit and a PR, with the clock in the test's hands
describe("a sendoff", function()
  local motion = require("yggdrasil.motion")
  local signpost = require("yggdrasil.signpost")
  local sendoff = require("yggdrasil.cinema.sendoff")
  local banner = require("yggdrasil.banner")
  local runes = require("yggdrasil.runes")
  local kept, tweens, steps, wins, size

  before_each(function()
    kept = {
      tween = motion.tween,
      enabled = motion.enabled,
      show = banner.show,
      pay = runes.after_banner,
    }
    tweens, steps = {}, {}
    wins = #vim.api.nvim_list_wins()
    size = { vim.o.columns, vim.o.lines }
    vim.o.columns, vim.o.lines = 100, 30
    rawset(motion, "enabled", function()
      return true
    end)
    rawset(motion, "tween", function(opts)
      tweens[#tweens + 1] = opts
      return { stop = function() end }
    end)
    rawset(banner, "show", function(name)
      steps[#steps + 1] = "banner " .. name
    end)
    rawset(runes, "after_banner", function(name)
      steps[#steps + 1] = "runes " .. name
    end)
  end)

  after_each(function()
    motion.tween, motion.enabled = kept.tween, kept.enabled
    banner.show, runes.after_banner = kept.show, kept.pay
    vim.o.columns, vim.o.lines = size[1], size[2]
  end)

  local function opts(name)
    return {
      banner = name,
      subtitle = "Add Inde's anniversary playlist",
      caption = "PR #14",
      on_covered = function()
        steps[#steps + 1] = "draft closed"
      end,
      on_done = function(played)
        steps[#steps + 1] = played and "played" or "no scene"
      end,
    }
  end

  local function legs(count)
    assert.is_true(vim.wait(4000, function()
      return #tweens == count
    end))
  end

  local function play_whole()
    legs(1)
    tweens[1].on_frame(1, 1)
    tweens[1].on_done()
    legs(2)
    tweens[2].on_frame(0.5, 0.5)
    tweens[2].on_done()
  end

  for scene, name in pairs({ crossing = "felled", premiere = "great" }) do
    it("closes the draft behind the " .. scene .. " and gives the screen back", function()
      sendoff[scene](vim.api.nvim_get_current_buf(), opts(name))
      play_whole()
      assert.same({ "draft closed", "runes " .. name, "played" }, steps)
      assert.equal(wins, #vim.api.nvim_list_wins())
      assert.is_false(signpost.traveling())
    end)

    it("leaves the banner to it when Claire already left before the " .. scene, function()
      sendoff[scene](vim.api.nvim_get_current_buf() + 999, opts(name))
      assert.same({ "draft closed", "banner " .. name, "no scene" }, steps)
      assert.equal(0, #tweens)
    end)
  end

  it("ends at once on any key and keeps every promise once", function()
    sendoff.premiere(vim.api.nvim_get_current_buf(), opts("great"))
    legs(1)
    vim.api.nvim_feedkeys("x", "xt", false)
    assert.is_true(vim.wait(1000, function()
      return not signpost.traveling()
    end))
    assert.same({ "draft closed", "runes great", "played" }, steps)
    assert.equal(wins, #vim.api.nvim_list_wins())
  end)

  it("fits the world again when Malenia's terminal changes size", function()
    sendoff.premiere(vim.api.nvim_get_current_buf(), opts("great"))
    legs(1)
    vim.o.columns, vim.o.lines = 120, 36
    tweens[1].on_frame(0.5, 0.5)
    local found
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      found = found or vim.wo[win].winhighlight == "Normal:YggPremiereNight" and win
    end
    assert.is_truthy(found)
    assert.equal(120, vim.api.nvim_win_get_width(found or -1))
    play_whole()
  end)

  it("crosses instead where a whole world does not fit", function()
    vim.o.columns = 60
    sendoff.premiere(vim.api.nvim_get_current_buf(), opts("great"))
    legs(1)
    assert.equal(signpost.actions.FRAME_MS, tweens[1].frame_ms)
    play_whole()
  end)
end)
