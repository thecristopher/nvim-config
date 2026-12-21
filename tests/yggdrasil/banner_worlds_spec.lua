local actions = require("yggdrasil.banner.actions")
local profiles = require("yggdrasil.banner.actions.profiles")
local elizabeth = require("yggdrasil.franchise.lore.elizabeth")

describe("world banners", function()
  it("follows the character's world inside Elizabeth", function()
    local expected = {
      moonrise_towers = { "ENCOUNTER WON", "sigil" },
      westview = { "VILLAIN DEFEATED", "comic" },
      limbo = { "VILLAIN DEFEATED", "comic" },
      limgrave = { "ENEMY FELLED", "band" },
      raccoon_city = { "THREAT NEUTRALIZED", "monitor" },
      azarath = { "THREAT CONTAINED", "comic" },
      shiranui = { "K.O.", "arena" },
      makai = { "PREY VANQUISHED", "sigil" },
      dispatch = { "CALL RESOLVED", "monitor" },
    }
    for _, region in ipairs(elizabeth.regions) do
      local kind = assert(actions.resolve("felled", elizabeth, region))
      assert.is_truthy(profiles[region.universe], region.name)
      if expected[region.name] then
        assert.same(expected[region.name], { kind.text, kind.look }, region.name)
      end
    end
  end)

  it("does not inherit the film slate when a different world loses", function()
    local er = assert(actions.resolve("died", elizabeth, { universe = "elden_ring" }))
    assert.equal("YOU DIED", er.text)
    assert.equal("band", er.look)
    assert.equal(1400, er.letter_ms)
    local re = assert(actions.resolve("died", elizabeth, { universe = "resident_evil" }))
    assert.equal("blackout", re.look)
    assert.is_true(re.drip)
    local bg = assert(actions.resolve("died", elizabeth, { universe = "baldurs_gate_3" }))
    assert.equal("PARTY DEFEATED", bg.text)
    assert.equal("sigil", bg.look)
  end)

  it("keeps custom lore and per-call titles usable without mutating defaults", function()
    local before = vim.deepcopy({ actions.KINDS, profiles, elizabeth.banner_styles })
    local custom = { name = "custom", banners = { felled = "DONE" } }
    assert.equal("DONE", assert(actions.resolve("felled", custom, {})).text)
    assert.equal("clapper", assert(actions.resolve("died", elizabeth, {})).look)
    assert.equal(
      "My quest",
      assert(actions.resolve("great", elizabeth, { universe = "marvel" }, { text = "My quest" })).text
    )
    assert.same(before, { actions.KINDS, profiles, elizabeth.banner_styles })
  end)

  it("fits every world's title and ornaments in narrow and wide editors", function()
    for world in pairs(profiles) do
      for _, name in ipairs({ "felled", "great", "died", "grace", "cleansed" }) do
        local kind = assert(actions.resolve(name, elizabeth, { universe = world }))
        local geometry = actions.geometry(kind, 40)
        assert.is_true(geometry.sub < geometry.height)
        if kind.drip then
          assert.is_true(geometry.sub > geometry.text + actions.DRIP_DEPTH)
        end
        for _, width in ipairs({ 8, 12, 24, 80, 160 }) do
          assert.is_true(vim.fn.strdisplaywidth(actions.title(kind, width)) <= width)
          for _, piece in ipairs(actions.ornaments(kind, width, geometry)) do
            assert.is_true(piece.col >= 0)
            assert.is_true(piece.col + vim.fn.strdisplaywidth(piece.text) <= width)
            assert.is_true(piece.row >= 0 and piece.row < geometry.height)
          end
        end
      end
    end
  end)

  it("reveals BG3 from the center and scans RE from the left", function()
    local bg = assert(actions.resolve("felled", elizabeth, { universe = "baldurs_gate_3" }))
    assert.is_true(actions.letter_alpha(5, 300, bg, 9) > actions.letter_alpha(1, 300, bg, 9))
    assert.equal(actions.letter_alpha(1, 300, bg, 9), actions.letter_alpha(9, 300, bg, 9))
    local re = assert(actions.resolve("felled", elizabeth, { universe = "resident_evil" }))
    assert.is_true(actions.ornament_alpha(1, 40, 200, re) > actions.ornament_alpha(40, 40, 200, re))
    assert.equal(0, actions.ornament_alpha(1, 40, re.duration, re))
  end)

  it("uses cinematic bars and crumbling code only where the world requests them", function()
    local cinema = require("yggdrasil.cinema.actions")
    for world in pairs(profiles) do
      local won = assert(actions.resolve("felled", elizabeth, { universe = world }))
      local died = assert(actions.resolve("died", elizabeth, { universe = world }))
      assert.equal(world == "elden_ring", cinema.letterboxed("felled", won))
      assert.equal(world == "elden_ring", actions.rains("died", "", true, died))
      assert.is_false(actions.rains("died", "", false, died))
    end
  end)
end)

describe("world banner rendering", function()
  local motion = require("yggdrasil.motion")
  local original, frame
  before_each(function()
    original = {
      enabled = motion.enabled,
      tween = motion.tween,
      cinema = vim.g.yggdrasil_cinema,
      pixels = vim.g.yggdrasil_pixels,
      banners = vim.g.yggdrasil_banners,
    }
    vim.g.yggdrasil_cinema, vim.g.yggdrasil_pixels, vim.g.yggdrasil_banners = false, false, true
    rawset(motion, "enabled", function()
      return true
    end)
    rawset(motion, "tween", function(opts)
      frame = opts
      return { stop = function() end }
    end)
  end)
  after_each(function()
    if frame then
      frame.on_done()
    end
    motion.enabled, motion.tween = original.enabled, original.tween
    vim.g.yggdrasil_cinema, vim.g.yggdrasil_pixels, vim.g.yggdrasil_banners =
      original.cinema, original.pixels, original.banners
  end)

  it("renders all five moments in each world and cleans up after the animation", function()
    local banner = require("yggdrasil.banner")
    local current = vim.api.nvim_get_current_win()
    local windows = #vim.api.nvim_list_wins()
    for world in pairs(profiles) do
      for _, name in ipairs({ "felled", "great", "died", "grace", "cleansed" }) do
        local kind =
          assert(actions.resolve(name, elizabeth, { universe = world }, { rain = false }))
        banner.show(name, { kind = kind, subtitle = "Preview", sound = false, reward = false })
        assert.is_true(banner.busy())
        assert.equal(current, vim.api.nvim_get_current_win())
        assert.equal(windows + 1, #vim.api.nvim_list_wins())
        frame.on_frame(0.5, 0.5)
        frame.on_frame(1, 1)
        frame.on_done()
        assert.is_false(banner.busy())
        assert.equal(windows, #vim.api.nvim_list_wins())
      end
    end
  end)
end)
