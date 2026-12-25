local characters = require("yggdrasil.voice.characters")

describe("companion registry", function()
  it("keeps the existing companions and adds Scarlet Witch", function()
    assert.same({ "Aelith", "Magik", "Scarlet Witch", "Shadowheart" }, characters.names())
    assert.equal(12, #assert(characters.get("Scarlet Witch")).faces)
    for _, hero in ipairs({ "Shadowheart", "Magik", "Aelith" }) do
      local spec = assert(characters.get(hero))
      assert.equal(15, #spec.faces)
      for _, face in ipairs({ "daydreaming", "ahem", "teasing", "flustered" }) do
        assert.is_true(vim.tbl_contains(spec.faces, face))
        assert.equal(
          1,
          vim.fn.filereadable("images/companions/" .. spec.id .. "/" .. face .. ".png")
        )
      end
    end
    local spec = assert(characters.get("Aelith"))
    assert.is_nil(spec.outfit_state)
    assert.equal("aelith", characters.directory(spec, "armor"))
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
    local name, face = characters.parse("", "Aelith")
    assert.equal("Aelith", name)
    assert.equal("neutral", face)
  end)
  it("completes expressions after the whole character name", function()
    assert.same(characters.faces, characters.complete("Scarlet Witch "))
  end)
  it("resolves every Scarlet Witch expression to a distinct PNG", function()
    local avatar = require("yggdrasil.voice.avatar")
    local seen = {}
    assert.equal(12, #characters.faces)
    for _, face in ipairs(characters.faces) do
      local file = assert(avatar.file("Scarlet Witch", face))
      assert.is_truthy(vim.endswith(file, "/images/companions/scarlet_witch/" .. face .. ".png"))
      local content = table.concat(vim.fn.readfile(file, "b"), "\n")
      assert.is_true(vim.startswith(content, "\137PNG\r\n\26\n"))
      local digest = vim.fn.sha256(content)
      assert.is_nil(seen[digest], face)
      seen[digest] = face
    end
  end)

  it("keeps Claire's portrait available when her expression is missing", function()
    assert.is_true(characters.register({
      id = "claire_redfield",
      name = "Claire Redfield",
      portrait = "elizabeth_jill.jpg",
    }))
    local file = assert(require("yggdrasil.voice.avatar").file("Claire Redfield", "happy"))
    assert.is_true(vim.endswith(file, "/images/portraits/elizabeth_jill.jpg"))
    assert.equal(1, vim.fn.filereadable(file))
  end)
end)
