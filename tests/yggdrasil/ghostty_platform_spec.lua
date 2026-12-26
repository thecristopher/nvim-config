local ghostty = require("yggdrasil.terminal.actions.ghostty")

describe("Ghostty on each system", function()
  it("keeps Claire's file where macOS always had it", function()
    local env = { HOME = "/Users/claire", XDG_CONFIG_HOME = "/elsewhere" }
    assert.equal("/Users/claire/.config/ghostty/yggdrasil", ghostty.file("mac", env))
  end)

  it("follows Malenia's config folder on Linux", function()
    local env = { HOME = "/home/malenia", XDG_CONFIG_HOME = "/home/malenia/haligtree" }
    assert.equal("/home/malenia/haligtree/ghostty/yggdrasil", ghostty.file("wsl", env))
    env.XDG_CONFIG_HOME = nil
    assert.equal("/home/malenia/.config/ghostty/yggdrasil", ghostty.file("linux", env))
  end)

  it("never signals a Ghostty too old to take it", function()
    assert.is_true(ghostty.dressable("linux", "1.2.0"))
    assert.is_true(ghostty.dressable("wsl", "2.0.1"))
    assert.is_false(ghostty.dressable("linux", "1.1.3"))
    assert.is_false(ghostty.dressable("linux", nil))
    assert.is_true(ghostty.dressable("mac", nil))
    assert.is_false(ghostty.dressable("windows", "1.2.0"))
  end)

  it("leaves the Dock icon to macOS", function()
    local settings = { ["macos-icon"] = "custom-style", ["background-opacity"] = 0.9 }
    assert.same({ ["background-opacity"] = 0.9 }, ghostty.settings_for(settings, "linux"))
    assert.same(settings, ghostty.settings_for(settings, "mac"))
  end)

  it("finds the Ghostty Inde's editor runs in and not another one", function()
    local listing = table.concat({
      "    1     0 systemd",
      "   40     1 ghostty",
      "   50     1 /usr/bin/ghostty",
      "   60    50 zsh",
      "   70    60 nvim",
    }, "\n")
    assert.equal(50, ghostty.owner(listing, 70))
  end)

  it("signals nobody from a tmux Claire left running", function()
    assert.is_nil(
      ghostty.owner("1 0 systemd\n8 1 tmux: server\n9 8 zsh\n10 9 nvim\n20 1 ghostty", 10)
    )
  end)
end)
