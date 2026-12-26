-- the road every travel shares, with the clock in the test's hands
describe("a travel", function()
  local signpost, motion, kept, tweens, steps

  before_each(function()
    motion = require("yggdrasil.motion")
    signpost = require("yggdrasil.signpost")
    kept = { tween = motion.tween, enabled = motion.enabled }
    tweens, steps = {}, {}
    rawset(motion, "enabled", function()
      return true
    end)
    rawset(motion, "tween", function(opts)
      tweens[#tweens + 1] = opts
      return { stop = function() end }
    end)
  end)

  after_each(function()
    motion.tween, motion.enabled = kept.tween, kept.enabled
  end)

  local function note(step)
    return function()
      steps[#steps + 1] = step
    end
  end

  local function play(on_covered, ready)
    local state = { on_covered = on_covered or note("loaded"), on_done = note("cleared") }
    signpost.play(state, {
      ready = ready,
      duration = 1000,
      covered = 0.3,
      frame = function() end,
      close = note("closed"),
    })
    return state
  end

  local function next_leg(count)
    return vim.wait(1000, function()
      return #tweens == count
    end)
  end

  it("lets Rennala leave while her frames are loading", function()
    local ready = { done = false }
    local state = play(nil, ready)
    assert.equals(0, #tweens)
    signpost.skip(state, note("closed"))
    ready.done = true
    vim.wait(80, function()
      return #tweens > 0
    end)
    assert.equals(0, #tweens)
    assert.same({ "closed", "loaded", "cleared" }, steps)
  end)

  it("starts the fight once the frames are ready", function()
    local ready = { done = false }
    local state = play(nil, ready)
    assert.equals(0, #tweens)
    ready.done = true
    assert.is_true(next_leg(1))
    signpost.skip(state, note("closed"))
  end)

  it("opens only once Inde's project has loaded behind it", function()
    play()
    assert.is_true(signpost.traveling())
    tweens[1].on_done()
    assert.is_true(next_leg(2))
    assert.same({ "loaded" }, steps)
    tweens[2].on_done()
    assert.same({ "loaded", "closed", "cleared" }, steps)
    assert.is_false(signpost.traveling())
  end)

  it("tells the ones who waited that the screen is clear", function()
    local over = 0
    local id = vim.api.nvim_create_autocmd("User", {
      pattern = "YggdrasilTravelOver",
      callback = function()
        over = over + 1
      end,
    })
    play()
    tweens[1].on_done()
    next_leg(2)
    assert.equal(0, over)
    tweens[2].on_done()
    assert.equal(1, over)
    vim.api.nvim_del_autocmd(id)
  end)

  it("still lets Claire out when the project fails to load", function()
    local notify, told = vim.notify, ""
    rawset(vim, "notify", function(message)
      told = message
    end)
    play(function()
      error("the haligtree is closed")
    end)
    tweens[1].on_done()
    local opened = next_leg(2)
    vim.notify = notify
    assert.is_true(opened)
    assert.is_truthy(told:find("the haligtree is closed", 1, true))
    tweens[2].on_done()
    assert.is_false(signpost.traveling())
  end)

  it("stops where it was when Malenia leaves for somewhere else", function()
    local state = play()
    tweens[1].on_done()
    state.closed = true
    vim.wait(100)
    assert.equal(1, #tweens)
    assert.same({}, steps)
    signpost.finish(state)
  end)

  it("gives Inde's project the time it asks for and every other travel the same", function()
    local real, lengths = signpost.play, {}
    rawset(signpost, "play", function(_, opts)
      lengths[#lengths + 1] = opts.duration
      opts.close()
    end)
    for _, way in ipairs({ "fog", "door", "portal" }) do
      local travel = require("yggdrasil." .. way)
      local go = travel.roll or travel.open
      go("anniversary-playlist", { effect = way })
      go("anniversary-playlist", { effect = way, duration = signpost.actions.PROJECT_MS })
    end
    signpost.play = real
    local short, long = signpost.actions.DURATION, signpost.actions.PROJECT_MS
    assert.is_true(long > short)
    assert.same({ short, long, short, long, short, long }, lengths)
  end)

  it("keeps covering the screen when the session of Inde's project closes every float", function()
    for _, way in ipairs({ "fog", "door", "portal" }) do
      tweens = {}
      local before = #vim.api.nvim_list_wins()
      local travel = require("yggdrasil." .. way)
      local go = travel.roll or travel.open
      go("anniversary-playlist", {
        effect = way,
        on_covered = function()
          vim.cmd("silent only")
        end,
      })
      assert.equal(before + 1, #vim.api.nvim_list_wins())
      tweens[1].on_done()
      assert.is_true(next_leg(2))
      assert.equal(before + 1, #vim.api.nvim_list_wins(), way .. " lost its cover")
      tweens[2].on_frame(0.5, 0.5)
      tweens[2].on_done()
      assert.equal(before, #vim.api.nvim_list_wins())
    end
  end)

  it("follows Claire to the tab her project opens in", function()
    require("yggdrasil.portal").open("anniversary-playlist", {
      effect = "portal",
      on_covered = function()
        vim.cmd.tabnew()
      end,
    })
    tweens[1].on_done()
    assert.is_true(next_leg(2))
    assert.equal(2, #vim.api.nvim_tabpage_list_wins(0))
    tweens[2].on_done()
    assert.equal(1, #vim.api.nvim_tabpage_list_wins(0))
    vim.cmd("tabclose")
  end)

  it("ends at once when its frames cannot be drawn, with everything it promised done", function()
    play()
    tweens[1].on_fail()
    assert.same({ "closed", "loaded", "cleared" }, steps)
    assert.is_false(signpost.traveling())
    vim.wait(80)
    assert.equal(1, #tweens)
  end)

  it("tells everyone the screen is clear even when closing it fails", function()
    local notify = vim.notify
    rawset(vim, "notify", function() end)
    local state = { on_done = note("cleared") }
    signpost.play(state, {
      duration = 1000,
      covered = 0.3,
      frame = function() end,
      close = function()
        error("the door is stuck")
      end,
    })
    tweens[1].on_fail()
    vim.notify = notify
    assert.same({ "cleared" }, steps)
    assert.is_false(signpost.traveling())
  end)

  it("goes on while Inde moves or clicks the mouse, and ends with a key", function()
    local function press(key)
      vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(key, true, false, true), "tx", false)
      vim.wait(20)
    end
    signpost.play({ on_done = note("cleared") }, {
      duration = 1000,
      covered = 0.3,
      skippable = true,
      frame = function() end,
      close = note("closed"),
    })
    press("<MouseMove>")
    press("<ScrollWheelDown>")
    press("<LeftMouse>")
    assert.is_true(signpost.traveling())
    press("j")
    assert.is_false(signpost.traveling())
    assert.same({ "closed", "cleared" }, steps)
  end)

  it("never lets a busy editor skip part of the way to Claire", function()
    play()
    assert.equal(signpost.actions.MAX_STEP_MS, tweens[1].max_step)
  end)
end)
