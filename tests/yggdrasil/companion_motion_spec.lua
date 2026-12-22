local animation = require("yggdrasil.voice.animation")

describe("companion artwork", function()
  local characters = require("yggdrasil.voice.characters")
  local coverage = require("yggdrasil.voice.motion.coverage")

  for _, name in ipairs({ "Aelith", "Magik", "Shadowheart" }) do
    it("has seven compatible frames per classic expression for " .. name, function()
      local classic = coverage.character(assert(characters.get(name))).outfits[1]
      for _, face in ipairs(characters.faces) do
        local sheet = assert(classic.faces[face], face)
        assert.same({}, sheet.missing, face)
        assert.is_true(sheet.ready, face)
        assert.equal(7, sheet.count, face)
      end
    end)
  end
end)

describe("looping companion expression study", function()
  local saved, tick, stopped, draws, timing
  local names =
    { "yggdrasil.voice.avatar", "yggdrasil.hud.portrait", "yggdrasil.motion", "yggdrasil.ui.panel" }
  before_each(function()
    saved, draws, stopped = {}, {}, 0
    for _, name in ipairs(names) do
      saved[name] = package.loaded[name]
    end
    package.loaded[names[1]] = {
      available = function(hero, face)
        return hero .. "/" .. face
      end,
    }
    package.loaded[names[2]] = {
      show = function(_, file)
        draws[#draws + 1] = file
      end,
      close = function() end,
    }
    package.loaded[names[3]] = {
      enabled = function()
        return true
      end,
      loop = function(opts)
        timing = opts
        tick = opts.on_tick
        return {
          stop = function()
            stopped = stopped + 1
          end,
        }
      end,
    }
    package.loaded[names[4]] = {
      open = function()
        local buf = vim.api.nvim_create_buf(false, true)
        vim.bo[buf].bufhidden = "wipe"
        return vim.api.nvim_open_win(
          buf,
          false,
          { relative = "editor", row = 1, col = 1, width = 28, height = 14, style = "minimal" }
        )
      end,
    }
    animation.setup()
  end)
  after_each(function()
    animation.stop()
    for _, name in ipairs(names) do
      package.loaded[name] = saved[name]
    end
  end)
  it("holds Claire's first expression for a full beat regardless of the shared clock", function()
    animation.preview("Claire")
    assert.is_true(timing.from_start)
    assert.equal(650, timing.interval)
    assert.is_true(tick(649))
    assert.same({ "Claire/neutral" }, draws)
    assert.is_true(tick(650))
    assert.equal("Claire/thinking", draws[2])
  end)
  it("repeats the study without redrawing the shared neutral frame", function()
    animation.preview("Aelith")
    assert.same({ "Aelith/neutral" }, draws)
    assert.is_true(tick(100))
    assert.equal(1, #draws)
    assert.is_true(tick(650))
    assert.equal("Aelith/thinking", draws[2])
    assert.is_true(tick(1300))
    assert.equal("Aelith/happy", draws[3])
    assert.is_true(tick(1950))
    assert.equal("Aelith/neutral", draws[4])
    assert.is_true(tick(2600))
    assert.equal(4, #draws)
    assert.is_true(tick(3250))
    assert.equal("Aelith/thinking", draws[5])
  end)
  it("releases the loop on focus loss and rejects late frames", function()
    animation.preview("Aelith")
    vim.api.nvim_exec_autocmds("FocusLost", { group = "YggCompanionMotion" })
    assert.equal(1, stopped)
    assert.is_false(tick(650))
    assert.equal(1, #draws)
  end)
  it("cancels an older study before starting another", function()
    animation.preview("Aelith")
    local old = tick
    animation.preview("Aelith")
    assert.equal(1, stopped)
    assert.is_false(old(650))
    assert.equal(2, #draws)
  end)
  it("holds a static portrait when motion is disabled", function()
    package.loaded["yggdrasil.motion"].enabled = function()
      return false
    end
    tick = nil
    animation.preview("Aelith")
    assert.same({ "Aelith/neutral" }, draws)
    assert.is_nil(tick)
  end)
end)
