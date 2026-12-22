local api = vim.api
local studio = require("yggdrasil.voice.motion.studio")
local view = require("yggdrasil.voice.motion.studio_view")
local transport = require("yggdrasil.voice.motion.transport")
local profiles = require("yggdrasil.voice.motion.profiles")

describe("Studio playback", function()
  local original, tick, clock, held, stopped
  before_each(function()
    original = package.loaded["yggdrasil.motion"]
    stopped = 0
    package.loaded["yggdrasil.motion"] = {
      loop = function(opts)
        tick = opts.on_tick
        return {
          stop = function()
            stopped = stopped + 1
          end,
        }
      end,
    }
    clock = {
      speed = 1,
      render = function(...)
        held = { ... }
      end,
    }
  end)
  after_each(function()
    transport.stop(clock)
    package.loaded["yggdrasil.motion"] = original
  end)

  it("steps through consecutive poses and wraps in either direction", function()
    transport.start(clock, "neutral", nil, true)
    local old = tick
    transport.step(clock, -1)
    assert.equal(#clock.frames, clock.index)
    assert.is_false(old(675))
    transport.step(clock, 1)
    assert.equal(1, clock.index)
    transport.step(clock, 1)
    assert.is_true(clock.paused)
    assert.equal("lowered", held[1])
    assert.equal(75, held[4])
    assert.equal(1, stopped)
  end)

  it("preserves the current hold when changing speed while paused", function()
    transport.start(clock, "neutral", nil, true)
    tick(675)
    transport.toggle(clock)
    transport.toggle(clock, 1.5)
    assert.equal("lowered", held[1])
    assert.equal(50, held[4])
    transport.toggle(clock)
    tick(50)
    assert.equal("closed", held[1])
    tick(50 + clock.length * 2)
    assert.equal("closed", held[1])
  end)

  it("finishes only the latest reaction and respects the playback speed", function()
    local done = {}
    for _, face in ipairs({ "worried", "happy" }) do
      local old = tick
      transport.start(clock, face, nil, true, function()
        table.insert(done, face)
      end)
      if face == "happy" then
        assert.is_false(old(5000))
      end
    end
    transport.toggle(clock, 0.5)
    assert.is_true(tick(9999))
    assert.is_false(tick(10000))
    assert.same({ "happy" }, done)
  end)

  it("uses the profile duration for every animated expression", function()
    local timing = { blink = 1.4, rest = 0.8 }
    for _, face in ipairs(profiles.order) do
      transport.start(clock, face, timing, true)
      assert.equal(profiles.length(face, timing) * profiles.beat, clock.length)
    end
  end)
end)

describe("Studio controls", function()
  local s, saved, layers, tick, active, sizes
  local names = { "yggdrasil.motion", "yggdrasil.terminal", "yggdrasil.hud.portrait" }
  local function press(key)
    api.nvim_feedkeys(api.nvim_replace_termcodes(key, true, false, true), "x", false)
  end
  before_each(function()
    saved = { avatars = vim.g.yggdrasil_avatars, columns = vim.o.columns, lines = vim.o.lines }
    vim.g.yggdrasil_avatars = true
    vim.o.columns, vim.o.lines = 90, 32
    for _, name in ipairs(names) do
      saved[name] = package.loaded[name]
    end
    active, layers, sizes = true, {}, {}
    package.loaded[names[1]] = {
      enabled = function()
        return active
      end,
      loop = function(opts)
        tick = opts.on_tick
        return { stop = function() end }
      end,
    }
    package.loaded[names[2]] = {
      awaiting_images = function()
        return false
      end,
      can_draw = function()
        return true
      end,
    }
    package.loaded[names[3]] = {
      show = function(_, _, anchor, id)
        sizes[id] = { anchor.width, anchor.height }
      end,
      close = function(id)
        sizes[id] = nil
      end,
      layer = function(id, z)
        layers[id] = z
      end,
    }
    s = studio.open(function()
      s.cleanup()
    end, "Aelith neutral")
  end)
  after_each(function()
    if s then
      s.cleanup()
      if api.nvim_win_is_valid(s.win) then
        api.nvim_win_close(s.win, true)
      end
    end
    for _, name in ipairs(names) do
      package.loaded[name] = saved[name]
    end
    vim.g.yggdrasil_avatars = saved.avatars
    vim.o.columns, vim.o.lines = saved.columns, saved.lines
  end)

  it(
    "navigates faces vertically and cast horizontally without changing the selected face",
    function()
      press("j")
      assert.equal("happy", s.face)
      press("l")
      assert.not_equals("Aelith", s.spec.name)
      assert.equal("happy", s.face)
      press("h")
      press("k")
      assert.equal("Aelith", s.spec.name)
      assert.equal("neutral", s.face)
      assert.matches("neutral%s+7/7", api.nvim_buf_get_lines(s.buf, 0, 1, false)[1])
    end
  )

  it("keeps both sizes on the same pose and releases all layers on close", function()
    assert.same({ 14, 7 }, sizes.companion_studio_editor)
    assert.is_true(sizes.companion_studio[1] > 14)
    press("<Space>")
    press("]")
    local z = api.nvim_win_get_config(s.win).zindex + 3
    assert.equal(z, layers.gesture_companion_studio_lowered)
    assert.equal(z, layers.gesture_companion_studio_editor_lowered)
    press("r")
    assert.equal(1, s.clock.index)
    assert.is_false(s.clock.paused)
    press("q")
    assert.same({}, sizes)
  end)

  it("simulates editor reactions locally and returns to neutral", function()
    for key, face in pairs({ s = "happy", f = "worried", p = "happy", m = "smug" }) do
      press(key)
      assert.equal(face, s.face)
      tick(5000)
      assert.equal("neutral", s.face)
      assert.is_nil(s.event)
    end
  end)

  it("keeps static portraits accessible with motion off", function()
    active = false
    press("j")
    assert.equal("Motion off", s.label)
    assert.equal(2, vim.tbl_count(sizes))
    assert.is_nil(s.clock.handle)
  end)

  it("fits both the smallest panel and the first wide layout", function()
    assert.same({ height = 12, width = 32, wide = false }, view.layout(36, 21))
    assert.same({ height = 12, width = 58, wide = true }, view.layout(62, 21))
  end)
end)
