local characters = require("yggdrasil.voice.characters")
local profiles = require("yggdrasil.voice.motion.profiles")
local assets = require("yggdrasil.voice.motion.assets")
local player = require("yggdrasil.voice.motion.player")

describe("shared motion profiles", function()
  it("returns every expression to its own base pose", function()
    for _, face in ipairs(characters.faces) do
      assert.is_true(profiles.has(face), face)
      assert.is_true(vim.tbl_contains(profiles.order, face))
      assert.same({ "neutral", true }, { profiles.pose(0, face) })
      assert.same({ "neutral", false }, { profiles.pose(15000, face) })
    end
  end)

  it("finishes every editor reaction with a visible pause before dismissal", function()
    for _, face in ipairs({ "happy", "smug", "proud" }) do
      for _, timing in ipairs({ {}, { breath = 1.2, rest = 1.1 } }) do
        local interval = profiles.interval(face, timing, 5000)
        assert.is_true(interval <= profiles.beat)
        assert.equal("neutral", profiles.pose(4750 * profiles.beat / interval, face, timing))
        assert.is_false(select(2, profiles.pose(5000 * profiles.beat / interval, face, timing)))
      end
    end
    assert.equal(profiles.beat, profiles.interval("happy", nil, 10000))
  end)

  it("lets Claire hold a blink without slowing the first pause", function()
    local slow = { blink = 2 }
    assert.equal("lowered", profiles.pose(675, "neutral", slow))
    assert.equal("closed", profiles.pose(750, "neutral"))
    assert.equal("lowered", profiles.pose(750, "neutral", slow))
    assert.is_false(characters.register({ name = "Claire", id = "claire", motion = { rest = -1 } }))
  end)

  it("keeps a missing pose local to its expression and wardrobe", function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/motion/angry", "p")
    local png = "\137PNG\r\n\26\n\0\0\0\13IHDR"
    local function write(name, size)
      local f = assert(io.open(dir .. name, "wb"))
      f:write(png .. size)
      f:close()
    end
    write("/angry.png", "12345678")
    write("/motion/angry/closed.png", "12345678")
    write("/motion/angry/lowered.png", "12345679")
    local sheet = assets.inspect(dir .. "/angry.png")
    vim.fn.delete(dir, "rf")
    assert.equal(2, sheet.count)
    assert.is_false(sheet.ready)
    assert.is_true(vim.tbl_contains(sheet.missing, "lowered"))
    assert.is_nil(sheet.frames.lowered)
  end)

  it("resolves every installed face", function()
    for _, name in ipairs(characters.names()) do
      local spec = assert(characters.get(name))
      for _, face in ipairs(spec.faces) do
        local path = assets.path(spec, face, "classic")
        assert.is_true(assets.inspect(path).count > 0, path)
      end
    end
  end)

  it("keeps all twelve classic expressions on their own complete sheets", function()
    local folder = require("yggdrasil.utils").root() .. "/images/companions/aelith/"
    for _, face in ipairs(characters.faces) do
      local sheet = assets.inspect(folder .. face .. ".png")
      assert.is_true(sheet.ready, sheet.file)
      assert.equal(#profiles.poses, sheet.count)
      for pose, path in pairs(sheet.frames) do
        assert.equal(folder .. "motion/" .. face .. "/" .. pose .. ".png", path)
      end
    end
  end)
end)

describe("a finite portrait player", function()
  local portrait, motion, shown, ticks, stopped, enabled
  local anchor = { row = 0, col = 0, height = 8, width = 16 }
  local win = vim.api.nvim_get_current_win()
  local slot = "hud_face"
  local root = require("yggdrasil.utils").root() .. "/images/companions/aelith/"
  local file = root .. "neutral.png"

  before_each(function()
    shown, ticks, stopped, enabled = {}, {}, 0, true
    portrait = package.loaded["yggdrasil.hud.portrait"]
    motion = package.loaded["yggdrasil.motion"]
    package.loaded["yggdrasil.hud.portrait"] = {
      show = function(_, path, _, id)
        shown[id] = path
      end,
      close = function(id)
        shown[id] = nil
      end,
      layer = function(id)
        assert.is_truthy(shown[id])
      end,
    }
    package.loaded["yggdrasil.motion"] = {
      enabled = function()
        return enabled
      end,
      loop = function(opts)
        table.insert(ticks, opts.on_tick)
        return {
          stop = function()
            stopped = stopped + 1
          end,
        }
      end,
    }
  end)
  after_each(function()
    player.close(slot)
    package.loaded["yggdrasil.hud.portrait"] = portrait
    package.loaded["yggdrasil.motion"] = motion
  end)

  it("plays once across HUD refreshes and releases the extra layers", function()
    player.show(win, file, anchor, slot)
    assert.equal(7, vim.tbl_count(shown))
    player.show(win, file, vim.deepcopy(anchor), slot)
    assert.equal(1, #ticks)
    assert.is_true(ticks[1](750))
    assert.is_false(ticks[1](7200))
    assert.same({ [slot] = file }, shown)
    player.show(win, file, anchor, slot)
    assert.equal(1, #ticks)
  end)

  it("cancels a late frame when an incomplete expression replaces the portrait", function()
    player.show(win, file, anchor, slot)
    local angry = root .. "angry.png"
    player.show(win, angry, anchor, slot, { sheet = { file = angry, frames = {}, ready = false } })
    assert.equal(1, stopped)
    assert.is_false(ticks[1](750))
    assert.same({ [slot] = angry }, shown)
  end)

  it("drops the active blink when Studio replays with motion disabled", function()
    player.show(win, file, anchor, slot, { studio = true })
    assert.is_true(ticks[1](750))
    enabled = false
    player.show(win, file, anchor, slot, { studio = true })
    assert.same({ [slot] = file }, shown)
    assert.equal(1, stopped)
  end)

  it("keeps only the base when motion is disabled", function()
    enabled = false
    player.show(win, file, anchor, slot)
    assert.same({ [slot] = file }, shown)
    assert.equal(0, #ticks)
  end)
end)
