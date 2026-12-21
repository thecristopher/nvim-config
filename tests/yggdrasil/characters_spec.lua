local characters = require("yggdrasil.voice.characters")

describe("companion registry", function()
  it("keeps the existing companions and adds Scarlet Witch", function()
    assert.same({ "Magik", "Scarlet Witch", "Shadowheart", "Triss" }, characters.names())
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

describe("companion command names", function()
  it("preserves a multiword character name with an optional expression", function()
    local name, face = characters.parse("Scarlet Witch happy")
    assert.equal("Scarlet Witch", name)
    assert.equal("happy", face)
    name, face = characters.parse("Scarlet Witch")
    assert.equal("Scarlet Witch", name)
    assert.equal("neutral", face)
  end)
  it("keeps the current character when no name is supplied", function()
    local name, face = characters.parse("", "Triss")
    assert.equal("Triss", name)
    assert.equal("neutral", face)
  end)
  it("completes expressions after the whole character name", function()
    assert.same(characters.faces, characters.complete("Scarlet Witch "))
  end)
  it("uses the existing portrait while Scarlet Witch has no expression sheet", function()
    local file = assert(require("yggdrasil.voice.avatar").file("Scarlet Witch", "happy"))
    assert.is_truthy(file:find("/images/portraits/elizabeth_scarlet_witch.jpg", 1, true))
    assert.equal(1, vim.fn.filereadable(file))
  end)
end)
