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
