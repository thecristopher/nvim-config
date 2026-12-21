local actions = require("yggdrasil.skin.actions")
local chrome = require("yggdrasil.chrome.actions")
local banners = require("yggdrasil.banner.actions")
local elizabeth = require("yggdrasil.franchise.lore.elizabeth")
local profiles = require("yggdrasil.franchise.lore.elizabeth.presentation")

describe("character presentation", function()
  it("keeps shared defaults for a skin without a personal presentation", function()
    local shared = actions.presentation({})
    assert.equal(150, shared.motion.mode_ms)
    assert.equal(220, shared.motion.fade_ms)
    assert.equal(740, shared.motion.save_ms)
    assert.equal("center", shared.notify.title_pos)
    assert.equal("", shared.notify.caption)
  end)

  it("lets Malenia change one timing without losing the shared settings", function()
    local skin = { presentation = { motion = { mode_ms = 280 } } }
    local before = vim.deepcopy(skin)
    local resolved = actions.presentation(skin)
    assert.equal(280, resolved.motion.mode_ms)
    assert.equal(220, resolved.motion.fade_ms)
    resolved.motion.mode_ms = 10
    assert.same(before, skin)
  end)

  it("gives every role its own words, rhythm and popup signature", function()
    local signatures, normal = {}, {}
    for _, region in ipairs(elizabeth.regions) do
      local personal = actions.presentation(region.skin)
      local words = actions.for_region(elizabeth.chrome, personal.chrome)
      assert.is_truthy(require("yggdrasil.motion.actions").easings[personal.motion.easing])
      assert.is_true(personal.motion.mode_ms > 0)
      assert.is_true(personal.motion.fade_ms > 0)
      assert.is_true(personal.motion.save_ms > 0)
      assert.is_true(vim.tbl_contains({ "left", "center", "right" }, personal.notify.title_pos))
      signatures[personal.notify.caption] = true
      normal[chrome.mode_label("n", words)] = true
      for _, mode in ipairs({ "n", "i", "v", "R", "c", "t" }) do
        assert.is_true(#chrome.mode_label(mode, words) > 0)
      end
      local formats = chrome.cmdline_formats(
        words,
        actions.for_region(elizabeth.skin, region.skin).cmdline,
        region.skin.ornament
      )
      assert.is_truthy(formats.cmdline.title:find(personal.chrome.cmdline, 1, true))
      assert.equal(personal.chrome.notify.error, chrome.notify_title(nil, "error", words))
    end
    assert.equal(#elizabeth.regions, vim.tbl_count(signatures))
    assert.equal(#elizabeth.regions, vim.tbl_count(normal))
  end)

  it("makes Jill's response faster than Malenia's bloom", function()
    assert.is_true(profiles.raccoon_city.motion.mode_ms < profiles.haligtree.motion.mode_ms)
    assert.is_true(profiles.raccoon_city.motion.save_ms < profiles.haligtree.motion.save_ms)
  end)

  it("keeps explicit notification titles and timestamps beside the signature", function()
    local words = profiles.raccoon_city.chrome
    assert.equal("Claire's note", chrome.notify_title("Claire's note", "info", words))
    local added = 1700000000
    assert.equal("S.T.A.R.S.", chrome.notify_footer("info", added, "S.T.A.R.S."))
    assert.equal(
      "S.T.A.R.S.  " .. os.date("%H:%M", added),
      chrome.notify_footer("error", added, "S.T.A.R.S.")
    )
    assert.equal(os.date("%H:%M", added), chrome.notify_footer("warn", added, ""))
  end)

  it("lets the character dress a world banner while per-call choices still win", function()
    local region = elizabeth.regions[3]
    local before = vim.deepcopy({ region, banners.KINDS })
    local personal = assert(banners.resolve("felled", elizabeth, region))
    assert.equal("☽", personal.emblem)
    assert.equal(600, personal.letter_ms)
    assert.equal("ENCOUNTER WON", personal.text)
    local custom =
      assert(banners.resolve("felled", elizabeth, region, { letter_ms = 42, text = "Claire wins" }))
    assert.equal(42, custom.letter_ms)
    assert.equal("Claire wins", custom.text)
    local quiet = assert(banners.resolve("zone", elizabeth, region))
    assert.equal(banners.KINDS.zone.letter_ms, quiet.letter_ms)
    assert.same(before, { region, banners.KINDS })
  end)

  it("fits every character's celebration on narrow screens", function()
    for _, region in ipairs(elizabeth.regions) do
      for _, name in ipairs({ "felled", "great", "died", "grace", "cleansed" }) do
        local kind = assert(banners.resolve(name, elizabeth, region))
        for _, width in ipairs({ 8, 24, 80 }) do
          local geometry = banners.geometry(kind, 40)
          assert.is_true(vim.fn.strdisplaywidth(banners.title(kind, width)) <= width)
          for _, piece in ipairs(banners.ornaments(kind, width, geometry)) do
            assert.is_true(piece.col >= 0)
            assert.is_true(piece.col + vim.fn.strdisplaywidth(piece.text) <= width)
          end
        end
      end
    end
  end)

  it("previews a world without borrowing the active character's banner", function()
    local lore = actions.for_region(elizabeth, { skin = { presentation = profiles.raccoon_city } })
    local preview = assert(banners.resolve("felled", lore, { universe = "dispatch" }))
    assert.equal("DISPATCH / FIELD REPORT", preview.label)
    assert.equal(180, preview.letter_ms)
  end)
end)

describe("character chrome integration", function()
  local skin = require("yggdrasil.skin")
  local original
  before_each(function()
    original = skin.current
    rawset(skin, "current", function()
      return actions.for_region(elizabeth.skin, elizabeth.regions[7].skin)
    end)
  end)
  after_each(function()
    rawset(skin, "current", original)
  end)

  it("draws Jill's mode and notification popup from the active skin", function()
    assert.equal("READY", require("yggdrasil.chrome.modes").label())
    local buf = vim.api.nvim_create_buf(false, true)
    local ctx = { opts = {}, hl = { title = "Title", footer = "Comment" } }
    require("yggdrasil.chrome.notify").style(buf, {
      msg = "Claire cleared the room",
      level = "info",
      added = 1700000000,
      id = 1,
    }, ctx)
    assert.equal("left", ctx.opts.title_pos)
    assert.is_truthy(ctx.opts.title[1][1]:find("All clear", 1, true))
    assert.is_nil(ctx.opts.footer)
    local body = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    local _, count = body:gsub("S%.T%.A%.R%.S%.", "")
    assert.equal(1, count)
    assert.same({ "Claire cleared the room" }, vim.api.nvim_buf_get_lines(buf, 2, -1, false))
    vim.api.nvim_buf_delete(buf, { force = true })
  end)

  it("refreshes the cached command popup after a character switch", function()
    local previous = package.loaded["noice.config"]
    local format = { opts = { border = {} } }
    local config = { options = { cmdline = { format = { cmdline = format } } } }
    package.loaded["noice.config"] = config
    local group = vim.api.nvim_create_augroup("YggPresentationTest", { clear = true })
    require("yggdrasil.chrome.cmdline").setup(group)
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilRegionSettled", group = group })
    local title = format.opts.border.text.top
    rawset(skin, "current", function()
      return actions.for_region(elizabeth.skin, elizabeth.regions[8].skin)
    end)
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilRegionSettled", group = group })
    local changed = format.opts.border.text.top
    vim.api.nvim_del_augroup_by_id(group)
    package.loaded["noice.config"] = previous
    assert.is_truthy(title:find("Radio command", 1, true))
    assert.is_truthy(changed:find("Make the vow", 1, true))
  end)
end)
