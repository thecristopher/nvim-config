local tree = require("yggdrasil.opening.tree")
local hud = require("yggdrasil.hud.tree")
local opening = require("yggdrasil.opening")
local world = require("yggdrasil.hud.world")
local motion = require("yggdrasil.motion")

describe("the scene over Claire's HUD", function()
  local buf, places
  local kept = { plant = tree.plant, playing = opening.playing, enabled = motion.enabled }
  local scene = { row = 0, col = 0, width = 80, height = 20, scene = true, named = true }

  before_each(function()
    places = {}
    buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn["repeat"]({ (" "):rep(80) }, 24))
    rawset(tree, "plant", function(done, place)
      table.insert(places, place)
      kept.plant(done, place)
    end)
    rawset(motion, "enabled", function()
      return true
    end)
  end)
  after_each(function()
    hud.close()
    tree.plant, opening.playing, motion.enabled = kept.plant, kept.playing, kept.enabled
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  it("rises when the HUD opens, and never for a resize", function()
    hud.show(buf, scene)
    assert.is_true(places[1].arriving)
    hud.show(buf, vim.tbl_extend("force", scene, { width = 76 }))
    assert.equal(2, #places)
    assert.is_false(places[2].arriving)
  end)

  it("stands grown at once while motion is stilled", function()
    rawset(motion, "enabled", function()
      return false
    end)
    hud.show(buf, scene)
    assert.is_true(places[1].grown)
  end)

  it("rises again when the opening leaves", function()
    hud.show(buf, scene)
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilOpeningOver" })
    assert.equal(2, #places)
    assert.is_true(places[2].arriving)
  end)

  it("still rises when git counts Malenia's commits slower than the old clock runs", function()
    local ticks, waiting, shown_at = {}, {}, nil
    local loop, draw, now = motion.loop, tree.draw, vim.uv.now
    local late = 0
    rawset(motion, "loop", function(opts)
      local entry = { tick = opts.on_tick }
      ticks[#ticks + 1] = entry
      return {
        stop = function()
          entry.stopped = true
        end,
      }
    end)
    rawset(tree, "plant", function(done, place)
      kept.plant(function(grown)
        waiting[#waiting + 1] = function()
          done(grown)
        end
      end, place)
    end)
    rawset(tree, "draw", function(_, _, _, elapsed)
      shown_at = elapsed
    end)
    rawset(vim.uv, "now", function()
      return now() + late
    end)

    hud.show(buf, scene)
    vim.wait(2000, function()
      return #waiting == 1
    end)
    waiting[1]()
    -- the opening played for a while over the HUD, and leaves
    late = 20000
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilOpeningOver" })
    for _, entry in ipairs(vim.list_slice(ticks)) do
      if not entry.stopped then
        entry.tick()
      end
    end
    vim.wait(2000, function()
      return #waiting == 2
    end)
    waiting[2]()
    rawset(vim.uv, "now", now)
    motion.loop, tree.draw = loop, draw
    -- past its last beat the curtain is down, and nothing would lift it again
    assert.is_true(shown_at < 1000)
  end)

  describe("on a HUD somebody may not see", function()
    local rest, resting, quiet = require("yggdrasil.rest"), nil, nil
    local loop, draw, now, tick, drawn, late

    before_each(function()
      resting, quiet = rest.resting, rest.quiet_ms
      loop, draw, now = motion.loop, tree.draw, vim.uv.now
      drawn, late = 0, 0
      rawset(motion, "loop", function(opts)
        tick = opts.on_tick
        return { stop = function() end }
      end)
      rawset(tree, "draw", function()
        drawn = drawn + 1
      end)
      rawset(vim.uv, "now", function()
        return now() + late
      end)
      vim.api.nvim_win_set_buf(0, buf)
      hud.show(buf, vim.tbl_extend("force", scene, { scene = false }))
      vim.wait(2000, function()
        return drawn > 0
      end)
      drawn = 0
    end)

    after_each(function()
      rest.resting, rest.quiet_ms = resting, quiet
      motion.loop, tree.draw, vim.uv.now = loop, draw, now
      vim.cmd("silent! tabonly")
    end)

    it("draws nothing while Claire is in another tab, and goes on when she is back", function()
      vim.cmd.tabnew()
      assert.is_nil(tick())
      assert.equal(0, drawn)
      vim.cmd.tabprevious()
      late = 10000
      tick()
      assert.equal(1, drawn)
    end)

    it("draws nothing under the rest", function()
      rawset(rest, "resting", function()
        return true
      end)
      assert.is_nil(tick())
      assert.equal(0, drawn)
    end)

    it("slows down once nobody types, until the next key", function()
      local since = 61000
      rawset(rest, "quiet_ms", function()
        return since
      end)
      late = 160
      tick()
      assert.equal(0, drawn)
      late = 1000
      tick()
      assert.equal(1, drawn)
      late, since = 1160, 20
      tick()
      assert.equal(2, drawn)
    end)
  end)

  it("stays on the page in a companion's place", function()
    hud.show(buf, { row = 2, col = 0, width = 30, height = 12 })
    assert.is_true(places[1].page)
    assert.is_true(places[1].grown)
    assert.is_false(places[1].name)
  end)
end)

describe("the night under the tree", function()
  after_each(function()
    world.nightfall(false)
  end)

  it("becomes the base of every HUD color, and tells when it changed", function()
    local page = world.palette_and_blend().base
    assert.is_true(world.nightfall(true))
    assert.is_false(world.nightfall(true))
    assert.equal(tree.night(), world.palette_and_blend().base)
    world.nightfall(false)
    assert.equal(page, world.palette_and_blend().base)
  end)
end)
