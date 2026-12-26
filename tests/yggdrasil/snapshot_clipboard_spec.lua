local clipboard = require("yggdrasil.snapshot.actions.clipboard")

local PNG = "/home/claire/Pictures/Yggdrasil/it's $(love).png"

local function everything()
  return true
end

local function nothing()
  return false
end

describe("copy", function()
  it("keeps osascript on Claire's Mac", function()
    assert.equal("osascript", clipboard.copy(PNG, "mac", nothing, {}).command[1])
  end)

  it("hands Windows the path through the environment, never inside the script", function()
    local copy = assert(clipboard.copy(PNG, "wsl", everything, { WSLENV = "HALIGTREE/u" }))
    assert.equal("powershell.exe", copy.command[1])
    assert.is_nil(table.concat(copy.command, " "):find("claire", 1, true))
    assert.equal(PNG, copy.env.YGGDRASIL_SNAPSHOT)
    assert.equal("HALIGTREE/u:YGGDRASIL_SNAPSHOT/p", copy.env.WSLENV)
  end)

  it("feeds the image to wl-copy on Malenia's Wayland desktop", function()
    local copy = assert(clipboard.copy(PNG, "linux", everything, { WAYLAND_DISPLAY = "wayland-0" }))
    assert.same({ "wl-copy", "--type", "image/png" }, copy.command)
    assert.is_true(copy.reads_png)
  end)

  it("copies nothing where Leon has no tool", function()
    assert.is_nil(clipboard.copy(PNG, "wsl", nothing, {}))
    assert.is_nil(clipboard.copy(PNG, "linux", everything, {}))
  end)
end)

describe("saved_message", function()
  it("says where the file is when Inde could not copy it", function()
    assert.equal(
      "Saved ~/a.png, not copied to the clipboard",
      clipboard.saved_message("~/a.png", true, false, "wsl")
    )
  end)

  it("keeps the words Claire's Mac always used", function()
    assert.equal(
      "Saved ~/a.png, copied to the clipboard",
      clipboard.saved_message("~/a.png", true, true, "mac")
    )
    assert.equal("Saved ~/a.png", clipboard.saved_message("~/a.png", true, false, "mac"))
  end)
end)
