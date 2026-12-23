local commands = require("yggdrasil.music.actions.service")
local service = require("yggdrasil.music.service")
local soundtrack = require("yggdrasil.music.soundtrack")
local claire = {
  name = "Anniversary",
  artistName = "Claire Redfield",
  albumName = "For Inde",
  playParams = { catalogId = "123" },
}
local data = { state = "playing", nowPlaying = claire, time = { currentTime = 14, duration = 130 } }
local track = assert(commands.snapshot(data))

describe("Music Center", function()
  it("keeps the catalog ID and playback clock for Claire's song", function()
    assert.equal("123", track.id)
    assert.equal(14, track.position)
    assert.is_true(track.playing)
    assert.is_nil(commands.snapshot({ state = "stopped" }))
  end)
  it("keeps original queue positions when one item has no metadata", function()
    local rows = commands.rows({ items = { {}, { track = { attributes = claire } } } }, true)
    assert.equal(1, rows[1].index)
    assert.equal("Anniversary", rows[1].title)
  end)
  it("reads a library with empty albums", function()
    local rows = commands.rows("Date\tMalenia\t\nAnniversary\tClaire Redfield\tFor Inde\n", false)
    assert.equal("", rows[1].album)
    assert.equal("For Inde", rows[2].album)
  end)
  it("passes song names as data to Music.app", function()
    local title = 'Inde "Love" Navarrete'
    local cmd = assert(commands.apple("save", { title = title }))
    assert.equal(title, cmd[5])
    assert.is_nil(cmd[3]:find(title, 1, true))
    assert.is_truthy(cmd[3]:find("set favorited of t to true", 1, true))
  end)
  it("changes the ambient glow with the playback clock", function()
    local ambient = require("yggdrasil.music.ambient")
    local _, first = ambient.colors("#000000", "#FFFFFF", 0)
    local _, last = ambient.colors("#000000", "#FFFFFF", 1800)
    assert.is_not.equal(first, last)
  end)
  it("prefers a project playlist to the night default", function()
    local config = {
      projects = { ["/claire"] = "Anniversary" },
      night = "Moon",
      project = "Day",
      tests = "Battle",
    }
    assert.equal("Anniversary", soundtrack.pick(config, "project", "/claire", 23))
    assert.equal("Moon", soundtrack.pick(config, "project", "/inde", 2))
    assert.equal("Day", soundtrack.pick(config, "project", "/inde", 6))
    assert.equal("Battle", soundtrack.pick(config, "tests", "/claire", 3))
    assert.is_nil(soundtrack.pick(config, "debug", "/claire", 3))
  end)
end)

describe("Cider library writes", function()
  local system, notify, calls, reply, message
  before_each(function()
    calls, reply, message = {}, vim.deepcopy(data), nil
    system, notify = vim.system, vim.notify
    vim.notify = function(text)
      message = text
    end
    rawset(vim, "system", function(cmd, _, cb)
      table.insert(calls, cmd)
      cb({
        code = 0,
        stdout = type(reply) == "string" and reply or vim.json.encode({ data = reply }) .. "\n200",
      })
    end)
  end)
  after_each(function()
    rawset(vim, "system", system)
    vim.notify = notify
  end)
  local function save()
    service.run("save", track, "cider")
    assert.is_true(vim.wait(500, function()
      return message ~= nil
    end))
  end
  it("adds only the confirmed song to the service", function()
    save()
    assert.equal(2, #calls)
    assert.is_truthy(vim.tbl_contains(calls[2], "POST"))
    assert.is_truthy(calls[2][#calls[2]]:find("/library/now-playing/add", 1, true))
  end)
  it("skips a song already saved", function()
    reply.nowPlaying.inLibrary = true
    save()
    assert.equal(1, #calls)
  end)
  it("never saves the next song after a track change", function()
    reply.nowPlaying.name = "Malenia's Theme"
    save()
    assert.equal(1, #calls)
  end)
  it("reports missing permissions without switching services", function()
    reply = "Denied\n403"
    save()
    assert.equal(1, #calls)
    assert.is_truthy(message:find("403"))
  end)
  it("rejects volume above full scale", function()
    service.run("volume", track, "cider", 101)
    assert.equal(0, #calls)
  end)
end)
