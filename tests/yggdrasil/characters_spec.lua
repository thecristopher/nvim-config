local characters = require("yggdrasil.voice.characters")

describe("companion registry", function()
  it("keeps the three existing companions and their twelve expressions", function()
    assert.same({ "Magik", "Shadowheart", "Triss" }, characters.names())
    assert.equal(12, #assert(characters.get("Triss")).faces)
    assert.equal("yggdrasil_triss_outfit.json", assert(characters.get("Triss")).outfit_state)
  end)

  it("lets Claire register a sheet with her own expressions", function()
    assert.is_true(
      characters.register({ id = "claire", name = "Claire", faces = { "neutral", "happy" } })
    )
    local spec = assert(characters.get("Claire"))
    assert.same({ "neutral", "happy" }, spec.faces)
    spec.faces[1] = "smug"
    assert.equal("neutral", assert(characters.get("Claire")).faces[1])
  end)

  it("refuses a portrait path that leaves the character directory", function()
    assert.is_false(characters.register({ id = "../wesker", name = "Wesker" }))
  end)

  it("keeps Malenia's default outfit until she unlocks the new one", function()
    local unlocked = false
    local spec = {
      id = "malenia",
      outfits = {
        armor = {
          folder = "malenia/armor",
          unlocked = function()
            return unlocked
          end,
        },
      },
    }
    assert.equal("malenia", characters.directory(spec, "armor"))
    unlocked = true
    assert.equal("malenia/armor", characters.directory(spec, "armor"))
  end)
end)
