local mix = require("yggdrasil.sound.actions.mixer")
local sound = require("yggdrasil.sound.actions")

describe("mixer", function()
  it("preserves the original volume for every event", function()
    local levels = mix.levels()
    for _, event in ipairs(sound.EVENTS) do
      assert.equal(sound.VOLUME, mix.gain(levels, event))
    end
    assert.equal(sound.VOLUME, mix.gain(levels, "voice"))
  end)
  it("keeps zero distinct from missing and isolates event groups", function()
    local levels =
      mix.levels({ master = 80, voice = 50, hud = 0, combat = 25, ambient = 10, effects = 1000 })
    assert.equal(0, mix.gain(levels, "hud_open"))
    assert.equal(0.4, mix.gain(levels, "voice"))
    assert.equal(0.2, mix.gain(levels, "died"))
    assert.equal(0.08, mix.gain(levels, "rest"))
    assert.equal(0.8, mix.gain(levels, "save"))
  end)
  it("passes gain to every player without starting one", function()
    assert.equal(
      "play voice 2 0.25 /hello there.mp3\n",
      sound.player_line("voice", 2, "/hello there.mp3", 0.25)
    )
    local function command(player)
      return assert(sound.command("song", function(name)
        return name == player
      end, 0.25))
    end
    assert.equal("0.25", command("afplay")[3])
    assert.equal("--volume=16384", command("paplay")[2])
    assert.equal("25", command("ffplay")[7])
  end)
end)
