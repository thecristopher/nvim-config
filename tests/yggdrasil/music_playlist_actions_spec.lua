local playlist = require("yggdrasil.music.actions.playlist")

describe("pick", function()
  it("plays Claire and Inde's shared playlist in every world", function()
    assert.equal("Claire & Inde", playlist.pick("Claire & Inde", "elden_ring", "limgrave"))
  end)

  it("plays nothing when no playlist is set", function()
    assert.is_nil(playlist.pick(nil, "elden_ring", "limgrave"))
    assert.is_nil(playlist.pick("  ", "elden_ring", "limgrave"))
  end)

  local playlists = {
    ["elden_ring/limgrave"] = "Malenia's Waltz",
    caelid = "Scarlet Rot Love Songs",
    resident_evil = "Raccoon City Date Night",
    default = "Inde's Focus Mix",
  }

  it("prefers the playlist named for the franchise and region", function()
    assert.equal("Malenia's Waltz", playlist.pick(playlists, "elden_ring", "limgrave"))
  end)

  it("falls back to the region, then the franchise, then the default", function()
    assert.equal("Scarlet Rot Love Songs", playlist.pick(playlists, "elden_ring", "caelid"))
    assert.equal("Raccoon City Date Night", playlist.pick(playlists, "resident_evil", "rpd"))
    assert.equal("Inde's Focus Mix", playlist.pick(playlists, "elizabeth", "vanity"))
  end)

  it("plays nothing when the table has no key for this world", function()
    assert.is_nil(playlist.pick({ caelid = "Scarlet Rot Love Songs" }, "elden_ring", "limgrave"))
  end)
end)

describe("play_command", function()
  it("asks Music.app to play the playlist by name", function()
    local command = playlist.play_command("Inde's Focus Mix")
    assert.equal("osascript", command[1])
    assert.equal('tell application "Music" to play playlist "Inde\'s Focus Mix"', command[3])
  end)

  it("keeps quotes inside the name from closing the AppleScript string", function()
    local command = playlist.play_command('Claire\'s "Anniversary"')
    assert.equal(
      'tell application "Music" to play playlist "Claire\'s \\"Anniversary\\""',
      command[3]
    )
  end)
end)

describe("music_pause_command", function()
  it("pauses Music.app only when it is running", function()
    local command = playlist.music_pause_command()
    assert.truthy(command[3]:find('if application "Music" is running', 1, true))
    assert.truthy(command[3]:find("pause", 1, true))
  end)
end)
