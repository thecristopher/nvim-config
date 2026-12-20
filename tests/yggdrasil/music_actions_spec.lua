local actions = require("yggdrasil.music.actions")

local CLAIRE_SONG = vim.json.encode({
  status = "ok",
  info = {
    name = "Anniversary Waltz",
    artistName = "Claire Redfield",
    albumName = "Notes for Inde",
    currentPlaybackTime = 61.5,
    durationInMillis = 193000,
    artwork = { url = "https://is1-ssl.mzstatic.com/image/thumb/terrasave/{w}x{h}bb.jpg" },
  },
})

describe("cider_command", function()
  it("asks Cider what is playing without a token when auth is off", function()
    local cmd = assert(actions.cider_command("now-playing", "GET", nil))
    assert.same({
      "curl",
      "-s",
      "--max-time",
      "1",
      "-X",
      "GET",
      "-w",
      "\n%{http_code}",
      actions.CIDER_URL .. "/now-playing",
    }, cmd)
  end)

  it("sends Inde's token in both header spellings", function()
    local cmd = assert(actions.cider_command("next", "POST", "inde-loves-claire"))
    assert.is_true(vim.tbl_contains(cmd, "apptoken: inde-loves-claire"))
    assert.is_true(vim.tbl_contains(cmd, "apitoken: inde-loves-claire"))
    assert.equal(actions.CIDER_URL .. "/next", cmd[#cmd])
  end)
end)

describe("cider_answer", function()
  it("hands over the body when Cider plays Claire's song", function()
    local body, status = actions.cider_answer('{"status":"ok","is_playing":true}\n200')
    assert.equal('{"status":"ok","is_playing":true}', body)
    assert.equal(200, status)
  end)

  it("keeps the status but drops the body when Cider turns Wesker away", function()
    local body, status = actions.cider_answer("Unauthorized\n403")
    assert.is_nil(body)
    assert.equal(403, status)
  end)

  it("gives nothing when Cider is closed", function()
    assert.is_nil(actions.cider_answer(nil))
    assert.is_nil(select(2, actions.cider_answer("\n000")))
  end)
end)

describe("cider_refused", function()
  it("tells a missing token from a closed Cider", function()
    assert.is_true(actions.cider_refused(401))
    assert.is_true(actions.cider_refused(403))
    assert.is_false(actions.cider_refused(nil))
    assert.is_false(actions.cider_refused(200))
  end)
end)

describe("parse_cider_playing", function()
  it("tells Malenia's playlist is playing", function()
    assert.is_true(actions.parse_cider_playing('{"status":"ok","is_playing":true}'))
  end)

  it("tells it is paused", function()
    assert.is_false(actions.parse_cider_playing('{"status":"ok","is_playing":false}'))
  end)

  it("gives nil when Cider is closed or answers garbage", function()
    assert.is_nil(actions.parse_cider_playing(nil))
    assert.is_nil(actions.parse_cider_playing(""))
    assert.is_nil(actions.parse_cider_playing("Unauthorized"))
  end)
end)

describe("parse_cider_track", function()
  it("reads the song Claire picked for their date", function()
    assert.same({
      title = "Anniversary Waltz",
      artist = "Claire Redfield",
      album = "Notes for Inde",
      cover = "https://is1-ssl.mzstatic.com/image/thumb/terrasave/300x300bb.jpg",
      playing = true,
      position = 61.5,
      duration = 193,
    }, actions.parse_cider_track(CLAIRE_SONG, true))
  end)

  it("leaves the cover out when the song has no artwork", function()
    local track =
      assert(actions.parse_cider_track('{"status":"ok","info":{"name":"Love Note"}}', false))
    assert.is_nil(track.cover)
    assert.equal("", track.album)
  end)

  it("gives nil when nothing is loaded", function()
    assert.is_nil(actions.parse_cider_track('{"status":"ok","info":{}}', false))
    assert.is_nil(actions.parse_cider_track(nil, false))
  end)
end)

describe("music_control_command", function()
  it("skips the song only when Music is already open", function()
    local cmd = assert(actions.music_control_command("next"))
    assert.equal("osascript", cmd[1])
    assert.equal(
      'if application "Music" is running then tell application "Music" to next track',
      cmd[3]
    )
  end)

  it("refuses a control Wesker made up", function()
    assert.is_nil(actions.music_control_command("self_destruct"))
  end)
end)

describe("parse_music", function()
  it("reads the love song Malenia left playing", function()
    assert.same({
      title = "Scarlet Bloom",
      artist = "Malenia",
      album = "Haligtree Serenades",
      playing = true,
      position = 42.25,
      duration = 215,
    }, actions.parse_music("playing\t42.25\t215\tScarlet Bloom\tMalenia\tHaligtree Serenades\n"))
  end)

  it("knows when the song is paused", function()
    assert.is_false(actions.parse_music("paused\t1\t215\tScarlet Bloom\tMalenia\t").playing)
  end)

  it("reads the position with a decimal comma, the way a Spanish Mac writes it", function()
    local track =
      assert(actions.parse_music("playing\t12,5\t180,75\tCarta para Inde\tClaire Redfield\t"))
    assert.equal(12.5, track.position)
    assert.equal(180.75, track.duration)
  end)

  it("gives nil when Music is closed or stopped", function()
    assert.is_nil(actions.parse_music("closed\n"))
    assert.is_nil(actions.parse_music("stopped\n"))
    assert.is_nil(actions.parse_music(nil))
  end)
end)

describe("label", function()
  it("shows artist and title with the playing icon", function()
    local track = { title = "Shared Playlist", artist = "Inde Navarrete", playing = true }
    assert.equal("󰎈 Inde Navarrete · Shared Playlist", actions.label(track, 40))
  end)

  it("shows the pause icon and leaves the artist out when there is none", function()
    assert.equal(
      "󰏤 Love Note",
      actions.label({ title = "Love Note", artist = "", playing = false }, 40)
    )
  end)

  it("cuts a long title so the statusline keeps its room", function()
    local track = { title = "A Very Long Song For Claire", artist = "Leon", playing = true }
    assert.equal("󰎈 Leon · A Very…", actions.label(track, 14))
  end)

  it("stays empty when nothing plays", function()
    assert.equal("", actions.label(nil, 40))
  end)
end)

describe("cover_url", function()
  it("fills the size Apple Music leaves open", function()
    assert.equal("https://art/300x300bb.jpg", actions.cover_url("https://art/{w}x{h}bb.jpg", 300))
  end)

  it("keeps a URL that already has its size", function()
    assert.equal("https://art/640x640sr.jpg", actions.cover_url("https://art/640x640sr.jpg", 300))
  end)
end)

describe("url_extension", function()
  it("reads the extension of Claire's cover", function()
    assert.equal("png", actions.url_extension("https://art/claire.PNG"))
  end)

  it("falls back to jpg when the URL does not say", function()
    assert.equal("jpg", actions.url_extension("https://art/cover"))
  end)
end)

describe("cover_extension", function()
  it("names the formats Music reports", function()
    assert.equal("png", actions.cover_extension("«class PNG »"))
    assert.equal("jpg", actions.cover_extension("JPEG picture"))
  end)

  it("names the content types Windows reports", function()
    assert.equal("png", actions.cover_extension("image/png"))
    assert.equal("jpg", actions.cover_extension("image/jpeg"))
  end)

  it("gives nil when the song has no cover", function()
    assert.is_nil(actions.cover_extension(""))
    assert.is_nil(actions.cover_extension(nil))
  end)
end)

describe("music_cover_command", function()
  it("writes the cover where it is told, with quotes escaped", function()
    local script = actions.music_cover_command('/tmp/inde "mixtape"')[3]
    assert.truthy(script:find('POSIX file "/tmp/inde \\"mixtape\\""', 1, true))
  end)
end)

describe("apple_music", function()
  it("reaches Apple Music with AppleScript on macOS", function()
    assert.equal("osascript", actions.apple_music("mac").status()[1])
  end)

  it("reaches Apple Music through PowerShell on Windows", function()
    assert.equal("powershell.exe", actions.apple_music("windows").status()[1])
  end)

  it("gives nil on Linux, where only Cider plays", function()
    assert.is_nil(actions.apple_music("linux"))
  end)
end)

describe("cover_name", function()
  it("shares one cover for every song of Malenia's album", function()
    local first = { artist = "Malenia", album = "Haligtree Serenades", title = "Scarlet Bloom" }
    local second = { artist = "Malenia", album = "Haligtree Serenades", title = "Waterfowl Dance" }
    assert.equal(actions.cover_name(first), actions.cover_name(second))
  end)

  it("tells singles apart by title when there is no album", function()
    local note = { artist = "Inde Navarrete", album = "", title = "Love Note" }
    local date = { artist = "Inde Navarrete", album = "", title = "Date Night" }
    assert.are_not.equal(actions.cover_name(note), actions.cover_name(date))
  end)
end)

describe("track_key", function()
  it("names Inde's anniversary song by artist and title", function()
    local song = { artist = "Inde Navarrete", title = "Anniversary", playing = true }
    assert.equal("inde navarrete|anniversary", actions.track_key(song))
  end)

  it("hears the same song whichever player capitalized Claire's title", function()
    local cider = { artist = "Claire Redfield", title = "First Date" }
    local music = { artist = "Claire Redfield", title = "First date" }
    assert.equal(actions.track_key(cider), actions.track_key(music))
  end)

  it("gives nil while nothing plays", function()
    assert.is_nil(actions.track_key(nil))
  end)
end)

describe("announces", function()
  it("announces the next song of Claire's shared playlist", function()
    assert.is_true(actions.announces("Claire|First Date", "Claire|Second Date", true))
  end)

  it("keeps the first song heard at startup quiet", function()
    assert.is_false(actions.announces(nil, "Malenia|Waterfowl Dance", true))
  end)

  it("stays quiet when the same song comes back after a pause", function()
    assert.is_false(actions.announces("Malenia|Scarlet Bloom", "Malenia|Scarlet Bloom", true))
  end)

  it("stays quiet while nobody looks at the editor or nothing plays", function()
    assert.is_false(actions.announces("Claire|First Date", "Claire|Second Date", false))
    assert.is_false(actions.announces("Claire|First Date", nil, true))
  end)

  it("stays quiet while the panel or the HUD already names Inde's song", function()
    assert.is_false(actions.announces("Inde|Love Note", "Inde|Date Night", true, true))
  end)
end)

describe("notice", function()
  it("names the song and Malenia on one line, apart", function()
    local song = { artist = "Malenia", title = "Waterfowl Dance" }
    assert.equal("◈ Waterfowl Dance · Malenia", actions.notice(song, "◈"))
  end)

  it("leaves the artist line out when nobody is credited", function()
    assert.equal("■ Love Note", actions.notice({ artist = "", title = "Love Note" }, "■"))
  end)
end)

describe("lyric_label", function()
  it("sings Claire's line after the playing note", function()
    assert.equal(
      "󰎈 Meet me at the clock tower",
      actions.lyric_label("Meet me at the clock tower", 40)
    )
  end)
end)

describe("lyric_room", function()
  it("gives Claire's sung line all the room the rest of the bar leaves", function()
    -- a 200 column bar that rendered 150 wide with a 42 wide music piece leaves 108 for the rest
    assert.equal(200 - 108 - 2 - 1, actions.lyric_room(200, 150, 42, 40))
  end)

  it("never squeezes Malenia's verse under the width the song's name gets", function()
    assert.equal(40, actions.lyric_room(170, 200, 42, 40))
  end)

  it("lets Inde's whole line through once it fits", function()
    local line = "I kept our anniversary playlist on repeat all night long, waiting for you"
    local room = actions.lyric_room(240, 150, 42, 40)
    assert.equal("󰎈 " .. line, actions.lyric_label(line, room))
  end)
end)

describe("remarks", function()
  local gap = actions.REMARK_GAP_MS

  it("lets Inde remark on the song Claire just put on", function()
    assert.is_true(actions.remarks(nil, 1000, "claire:song", "inde:song", true))
  end)

  it("never remarks on the song already playing at startup", function()
    assert.is_false(actions.remarks(nil, 1000, nil, "malenia:song", true))
  end)

  it("stays quiet on the same song or on the silence after it", function()
    assert.is_false(actions.remarks(nil, 1000, "claire:song", "claire:song", true))
    assert.is_false(actions.remarks(nil, 1000, "claire:song", nil, true))
  end)

  it("stays quiet while Malenia works in another window", function()
    assert.is_false(actions.remarks(nil, 1000, "claire:song", "inde:song", false))
  end)

  it("waits the whole gap before the next remark", function()
    assert.is_false(actions.remarks(0, gap - 1, "claire:song", "inde:song", true))
    assert.is_true(actions.remarks(0, gap, "claire:song", "inde:song", true))
  end)
end)

describe("hub_item", function()
  local anniversary = {
    title = "Anniversary Waltz",
    artist = "Inde Navarrete",
    album = "Songs for Claire",
    playing = true,
  }

  it("names the song Inde plays for Claire with its artist and album", function()
    local item = actions.hub_item(anniversary, nil)
    assert.equal("Anniversary Waltz", item.name)
    assert.equal("Music", item.slot)
    assert.equal("Inde Navarrete, Songs for Claire.", item.desc)
  end)

  it("says when the song is paused", function()
    local item = actions.hub_item(vim.tbl_extend("force", anniversary, { playing = false }), nil)
    assert.equal("Inde Navarrete, Songs for Claire, paused.", item.desc)
  end)

  it("shows the line being sung when its details are checked", function()
    local lines = actions.hub_item(anniversary, "Dance with me, Malenia").check()
    assert.equal("Dance with me, Malenia", lines[#lines])
  end)
end)

describe("panel identity", function()
  it("tracks the song, album and source independently of truncated labels", function()
    local music = require("yggdrasil.music.actions")
    local first = { artist = ("X"):rep(60), title = "One", album = "Example", playing = true }
    local second = vim.tbl_extend("force", first, { title = "Two" })
    assert.equal(music.label(first, 40), music.label(second, 40))
    assert.is_true(music.changed(first, "cider", second, "cider"))
    assert.is_true(music.changed(first, "cider", first, "music"))
    assert.is_true(
      music.changed(first, "music", vim.tbl_extend("force", first, { album = "Live" }), "music")
    )
    assert.is_false(
      music.changed(first, "music", vim.tbl_extend("force", first, { position = 7 }), "music")
    )
  end)
end)
