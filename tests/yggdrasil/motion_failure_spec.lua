-- an animation that breaks halfway, driven by the real clock
describe("an animation that breaks", function()
  local motion, enabled, notify, told

  before_each(function()
    motion = require("yggdrasil.motion")
    enabled, notify, told = motion.enabled, vim.notify, {}
    rawset(motion, "enabled", function()
      return true
    end)
    rawset(vim, "notify", function(message)
      told[#told + 1] = message
    end)
  end)

  after_each(function()
    motion.enabled, vim.notify = enabled, notify
  end)

  --- Plays a tween whose frames break from a moment on, and names what ran after it.
  local function play(breaks_at, extra)
    local ran = {}
    local handle = motion.tween(vim.tbl_extend("force", {
      duration = 60,
      on_frame = function(_, raw)
        if raw >= breaks_at then
          error("the haligtree fell")
        end
      end,
      on_done = function()
        ran[#ran + 1] = "done"
      end,
    }, extra or {}))
    vim.wait(400, function()
      return #ran > 0
    end)
    vim.wait(80)
    return ran, handle
  end

  it("still cleans up after Malenia's petals", function()
    local ran, handle = play(0.3)
    assert.same({ "done" }, ran)
    assert.is_false(handle:running())
    assert.is_truthy(told[1]:find("the haligtree fell", 1, true))
  end)

  it("cleans up when the very first frame breaks", function()
    assert.same({ "done" }, (play(0)))
  end)

  it("lets a scene end its own way instead", function()
    local ways = {}
    local ran = play(0.3, {
      on_fail = function()
        ways[#ways + 1] = "failed"
      end,
    })
    assert.same({}, ran)
    assert.same({ "failed" }, ways)
  end)

  it("never ends twice when the ending is what breaks", function()
    local ends = 0
    play(2, {
      on_done = function()
        ends = ends + 1
        error("no letters from Inde")
      end,
    })
    assert.equal(1, ends)
    assert.equal(1, #told)
  end)

  it("tells a loop's scene to leave, once", function()
    local left = 0
    motion.loop({
      interval = 10,
      on_tick = function()
        error("the fire went out")
      end,
      on_fail = function()
        left = left + 1
      end,
    })
    vim.wait(100)
    assert.equal(1, left)
  end)
end)
