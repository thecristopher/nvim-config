local actions = require("yggdrasil.terminal.actions")

describe("detect", function()
  it("recognizes iTerm, where Claire codes today", function()
    assert.equal("iterm", actions.detect({ TERM_PROGRAM = "iTerm.app" }))
  end)

  it("recognizes Ghostty by its resources folder", function()
    assert.equal("ghostty", actions.detect({ GHOSTTY_RESOURCES_DIR = "/Applications/Ghostty.app" }))
  end)

  it("recognizes Kitty by its window id", function()
    assert.equal("kitty", actions.detect({ KITTY_WINDOW_ID = "1" }))
  end)

  it("admits when it does not know the terminal", function()
    assert.equal("unknown", actions.detect({}))
  end)
end)

describe("direct Ghostty detection", function()
  local env = { TERM = "xterm-ghostty", TERM_PROGRAM = "ghostty" }

  it("accepts two matching identifiers after a missed reply", function()
    assert.is_true(actions.direct_ghostty(env, "unknown"))
    assert.is_true(actions.direct_ghostty(env, nil))
    assert.is_false(actions.direct_ghostty({ TERM_PROGRAM = "ghostty" }, "unknown"))
    assert.is_false(actions.direct_ghostty({ TERM = "xterm-ghostty" }, "unknown"))
  end)

  it("respects the terminal reply and explicit overrides", function()
    assert.is_false(actions.direct_ghostty(env, "kitty"))
    assert.is_false(actions.direct_ghostty(env, "ghostty"))
    assert.is_false(actions.direct_ghostty(vim.tbl_extend("force", env, { SNACKS_GHOSTTY = "0" })))
  end)

  it("does not infer graphics through remote sessions or multiplexers", function()
    for _, key in ipairs({ "SSH_TTY", "SSH_CONNECTION", "SSH_CLIENT", "TMUX", "STY", "ZELLIJ" }) do
      assert.is_false(actions.direct_ghostty(vim.tbl_extend("force", env, { [key] = "1" })))
    end
  end)
end)

describe("images", function()
  it("draws real portraits in Ghostty", function()
    assert.is_true(actions.images("ghostty"))
  end)

  it("leaves iTerm to chafa", function()
    assert.is_false(actions.images("iterm"))
  end)
end)

describe("pixels_for", function()
  it("draws Inde's PNG valentine without ImageMagick", function()
    assert.is_true(actions.pixels_for("inde_valentine.png", false))
  end)

  it("leaves Claire's JPEG portrait to chafa without ImageMagick", function()
    assert.is_false(actions.pixels_for("claire.jpg", false))
  end)

  it("draws Malenia's JPEG once ImageMagick can convert it", function()
    assert.is_true(actions.pixels_for("malenia.jpg", true))
  end)
end)

describe("sequences", function()
  it("paints the terminal background with OSC 11", function()
    assert.equal("\27]11;#0E0908\7", actions.background("#0E0908"))
  end)

  it("gives the background back with OSC 111", function()
    assert.equal("\27]111\7", actions.reset_background())
  end)

  it("switches iTerm to Ada's profile", function()
    assert.equal(
      "\27]1337;SetProfile=Yggdrasil Resident Evil\7",
      actions.iterm_profile("Yggdrasil Resident Evil")
    )
  end)
end)

describe("ghostty_config", function()
  it("writes Malenia's font and opacity sorted by key", function()
    assert.same({
      "# written by Yggdrasil from the franchise skin, edits here are overwritten",
      "background-opacity = 0.94",
      "font-style = Light",
    }, actions.ghostty_config({ ["font-style"] = "Light", ["background-opacity"] = 0.94 }))
  end)

  it("turns Claire's blur off with a plain false", function()
    assert.equal(
      "background-blur = false",
      actions.ghostty_config({ ["background-blur"] = false })[2]
    )
  end)

  it("leaves only the header when there is nothing to wear", function()
    assert.equal(1, #actions.ghostty_config(nil))
  end)
end)

describe("parse_opacity", function()
  it("takes Inde's 0.9 as it is", function()
    assert.equal(0.9, actions.parse_opacity("0.9"))
  end)

  it("reads Malenia's 85 as a percentage", function()
    assert.equal(0.85, actions.parse_opacity("85"))
  end)

  it("reads Claire's 94% with the sign", function()
    assert.equal(0.94, actions.parse_opacity("94%"))
  end)

  it("refuses an opacity so low Leon could not read his love notes", function()
    assert.is_nil(actions.parse_opacity("5%"))
  end)

  it("refuses anything that is not a number", function()
    assert.is_nil(actions.parse_opacity("wesker"))
  end)
end)

describe("opacity_label", function()
  it("shows Claire and Inde's anniversary glass at 97%", function()
    assert.equal("97%", actions.opacity_label(0.97))
  end)
end)

describe("ghostty_config with stacked values", function()
  it("repeats the key for every shader of Malenia's glow, in order", function()
    assert.same(
      {
        "# written by Yggdrasil from the franchise skin, edits here are overwritten",
        "custom-shader = /shaders/grace_bloom.glsl",
        "custom-shader = /shaders/cursor_embers.glsl",
      },
      actions.ghostty_config({
        ["custom-shader"] = { "/shaders/grace_bloom.glsl", "/shaders/cursor_embers.glsl" },
      })
    )
  end)
end)

describe("with_shaders", function()
  it("resolves Claire's monitor and laser from the shaders folder", function()
    local settings = assert(
      actions.with_shaders(
        { ["font-size"] = 16 },
        { "elizabeth/crt", "elizabeth/cursor_laser" },
        "/yggdrasil/shaders"
      )
    )
    assert.same({
      "/yggdrasil/shaders/elizabeth/crt.glsl",
      "/yggdrasil/shaders/elizabeth/cursor_laser.glsl",
    }, settings["custom-shader"])
  end)

  it("animates the shaders so the cursor trail can move", function()
    local settings = assert(actions.with_shaders(nil, { "elizabeth/cursor_hearts" }, "/shaders"))
    assert.is_true(settings["custom-shader-animation"])
  end)

  it("keeps the font Inde picked when it stacks the shaders", function()
    local settings =
      assert(actions.with_shaders({ ["font-size"] = 16 }, { "elizabeth/grace_bloom" }, "/s"))
    assert.equal(16, settings["font-size"])
  end)

  it("leaves the skin's table untouched for Malenia's next fight", function()
    local skin = { ["font-size"] = 16 }
    actions.with_shaders(skin, { "elizabeth/grace_bloom" }, "/s")
    assert.is_nil(skin["custom-shader"])
  end)

  it("hands the settings back as they were when no shader is named", function()
    local skin = { ["font-size"] = 16 }
    assert.equal(skin, actions.with_shaders(skin, {}, "/s"))
  end)
end)

describe("franchise shaders", function()
  local root = require("yggdrasil.utils").root()

  for _, name in ipairs({ "elizabeth" }) do
    it(("finds every shader the %s skin names on disk"):format(name), function()
      local shaders = require("yggdrasil.franchise.actions").lore(name).skin.terminal.shaders
      assert.is_true(#shaders > 0)
      for _, shader in ipairs(shaders) do
        local path = vim.fs.joinpath(root, "shaders", shader .. ".glsl")
        assert.equal(1, vim.fn.filereadable(path), path)
      end
    end)
  end
end)

describe("with_opacity", function()
  it("lays Inde's choice over Malenia's skin", function()
    local skin = { ["font-style"] = "Light", ["background-opacity"] = 0.94 }
    assert.same(
      { ["font-style"] = "Light", ["background-opacity"] = 0.8 },
      actions.with_opacity(skin, 0.8)
    )
  end)

  it("leaves the skin's own table untouched", function()
    local skin = { ["background-opacity"] = 0.94 }
    actions.with_opacity(skin, 0.8)
    assert.equal(0.94, skin["background-opacity"])
  end)

  it("keeps the skin as it is when nothing was chosen", function()
    local skin = { ["background-opacity"] = 1 }
    assert.equal(skin, actions.with_opacity(skin, nil))
  end)

  it("still sets the opacity when Claire's skin has no Ghostty keys", function()
    assert.same({ ["background-opacity"] = 0.9 }, actions.with_opacity(nil, 0.9))
  end)
end)

describe("with_cell_opacity", function()
  it("lets Claire's notes float as translucent as the page under them", function()
    local settings = actions.with_cell_opacity({ ["background-opacity"] = 0.95 }) or {}
    assert.is_true(settings["background-opacity-cells"])
  end)

  it("leaves Malenia's opaque skin as it is", function()
    local skin = { ["background-opacity"] = 1 }
    assert.equal(skin, actions.with_cell_opacity(skin))
  end)

  it("leaves Inde's skin untouched when it names no opacity", function()
    assert.is_nil(actions.with_cell_opacity(nil))
  end)
end)

describe("body_groups", function()
  local base, mantle = 0x0E0908, 0x1A1412

  it("clears the body Claire writes Inde's love notes on", function()
    local groups = actions.body_groups({
      Normal = { fg = 0xFFFFFF, bg = base },
      SignColumn = { bg = base },
    })
    assert.same({ "Normal", "SignColumn" }, groups)
  end)

  it("keeps Malenia's floats solid on their own shade", function()
    local groups = actions.body_groups({
      Normal = { bg = base },
      NormalFloat = { bg = mantle },
    })
    assert.same({ "Normal" }, groups)
  end)

  it("clears the dimmed inactive windows too", function()
    local groups = actions.body_groups({ Normal = { bg = base }, NormalNC = { bg = mantle } })
    assert.same({ "Normal", "NormalNC" }, groups)
  end)

  it("leaves links and groups without a background alone", function()
    local groups = actions.body_groups({
      Normal = { bg = base },
      EndOfBuffer = { link = "Normal" },
      Comment = { fg = 0x888888 },
    })
    assert.same({ "Normal" }, groups)
  end)
end)

describe("others_alive", function()
  local function only(pids)
    return function(pid)
      return vim.tbl_contains(pids, pid)
    end
  end

  it("keeps Claire's nvim dressed while Inde's closes", function()
    assert.same({ 101 }, actions.others_alive({ "101", "202" }, 202, only({ 101, 202 })))
  end)

  it("forgets the nvim Wesker killed without saying goodbye", function()
    assert.same({}, actions.others_alive({ "101", "303" }, 202, only({ 202 })))
  end)

  it("ignores files that are not a pid", function()
    assert.same({}, actions.others_alive({ ".DS_Store" }, 202, only({ 202 })))
  end)
end)

describe("settled_by_other", function()
  it("tells Inde's nvim to redraw Claire's portrait after Claire's nvim reloads Ghostty", function()
    assert.is_true(actions.settled_by_other(actions.settle_note(101, 42), 202))
  end)

  it("lets the nvim that reloaded skip its own note, it already redrew", function()
    assert.is_false(actions.settled_by_other(actions.settle_note(202, 42), 202))
  end)

  it("ignores a note that is missing or was never written", function()
    assert.is_false(actions.settled_by_other(nil, 202))
    assert.is_false(actions.settled_by_other("", 202))
  end)
end)

describe("passthrough", function()
  it("leaves the sequence alone outside tmux", function()
    assert.equal("\27]111\7", actions.passthrough("\27]111\7", false))
  end)

  it("wraps it and doubles every escape inside tmux", function()
    assert.equal("\27Ptmux;\27\27]111\7\27\\", actions.passthrough("\27]111\7", true))
  end)
end)

describe("progress_bar", function()
  it("fills Ghostty's bar to Claire's upload percentage", function()
    assert.equal("\27]9;4;1;42\7", actions.progress_bar("value", 0.42))
  end)

  it("pulses while the end of Malenia's push is unknown", function()
    assert.equal("\27]9;4;3;0\7", actions.progress_bar("busy"))
  end)

  it("turns red when Wesker breaks the test run", function()
    assert.equal("\27]9;4;2;100\7", actions.progress_bar("error", 1))
  end)

  it("clears the bar once nothing is left", function()
    assert.equal("\27]9;4;0;0\7", actions.progress_bar("clear"))
  end)
end)

describe("desktop_notification", function()
  it("posts Inde's review title and body through OSC 777", function()
    assert.equal(
      "\27]777;notify;Review;Malenia's PR is ready\7",
      actions.desktop_notification("Review", "Malenia's PR is ready")
    )
  end)

  it("keeps semicolons and newlines from breaking Claire's love note apart", function()
    assert.equal(
      "\27]777;notify;Note;see you at 8 bring the playlist\7",
      actions.desktop_notification("Note", "see you at 8;\nbring the playlist")
    )
  end)
end)

describe("with_backdrop", function()
  it("hangs Malenia's scene behind the cells, covering the window", function()
    local settings = assert(actions.with_backdrop({ ["font-size"] = 16 }, "/state/haligtree.png"))
    assert.equal("/state/haligtree.png", settings["background-image"])
    assert.equal("cover", settings["background-image-fit"])
    assert.equal(16, settings["font-size"])
  end)

  it("leaves the settings as they were while the scene still renders", function()
    local skin = { ["font-size"] = 16 }
    assert.equal(skin, actions.with_backdrop(skin, nil))
  end)
end)

describe("font_file_prefix", function()
  it("finds Krypton's files the way Nerd Fonts names them", function()
    assert.equal("MonaspiceKrNerdFontMono", actions.font_file_prefix("MonaspiceKr Nerd Font Mono"))
  end)
end)

describe("with_fonts", function()
  local fonts = {
    family = "MonaspiceXe Nerd Font Mono",
    italic = "MonaspiceRn Nerd Font Mono",
    features = { "calt" },
  }
  local function only(...)
    local set = {}
    for _, name in ipairs({ ... }) do
      set[name] = true
    end
    return function(family)
      return set[family] == true
    end
  end

  it("dresses Malenia's editor in Xenon with Radon italics once both are installed", function()
    local settings = assert(actions.with_fonts({}, fonts, only(fonts.family, fonts.italic)))
    assert.equal(fonts.family, settings["font-family"])
    assert.equal(fonts.italic, settings["font-family-italic"])
    assert.same({ "calt" }, settings["font-feature"])
  end)

  it("keeps the skin's font on Claire's laptop without Monaspace", function()
    local settings = assert(
      actions.with_fonts({ ["font-family"] = "JetBrainsMono Nerd Font Mono" }, fonts, only())
    )
    assert.equal("JetBrainsMono Nerd Font Mono", settings["font-family"])
    assert.is_nil(settings["font-family-italic"])
    assert.is_nil(settings["font-feature"])
  end)

  it("hands the settings back when the skin names no fonts", function()
    local skin = { ["font-size"] = 16 }
    assert.equal(skin, actions.with_fonts(skin, nil, only()))
  end)
end)

describe("with_codepoint_map", function()
  it("draws the sigils from their own font in Inde's Ghostty", function()
    local settings = assert(actions.with_codepoint_map({}, "U+10E000-U+10E0FF=Yggdrasil Sigils"))
    assert.equal("U+10E000-U+10E0FF=Yggdrasil Sigils", settings["font-codepoint-map"])
  end)

  it("leaves the settings alone while the font is not installed", function()
    local skin = {}
    assert.equal(skin, actions.with_codepoint_map(skin, nil))
  end)
end)
