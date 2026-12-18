local translation = require("yggdrasil.music.actions.translation")

describe("enabled and language", function()
  it("translates unless the switch is off", function()
    assert.is_true(translation.enabled({}))
    assert.is_false(translation.enabled({ yggdrasil_lyrics_translation = false }))
  end)

  it("translates to Spanish unless another language is set", function()
    assert.equal("es", translation.language({}))
    assert.equal("ja", translation.language({ yggdrasil_lyrics_language = "ja" }))
  end)

  it("names common languages and leaves rare codes as they are", function()
    assert.equal("Spanish", translation.language_name("es"))
    assert.equal("tl", translation.language_name("tl"))
  end)
end)

describe("unique_lines", function()
  it("sends Claire's chorus once and skips the silent gaps", function()
    local lines = {
      { time = 1, text = "Inde, my love" },
      { time = 4, text = "" },
      { time = 6, text = "Meet me at the Terrasave roof" },
      { time = 9, text = "Inde, my love" },
    }
    assert.same(
      { "Inde, my love", "Meet me at the Terrasave roof" },
      translation.unique_lines(lines)
    )
  end)
end)

describe("prompt", function()
  it("numbers every line and names the language", function()
    local prompt = translation.prompt({ "Malenia waits", "under the Haligtree" }, "es")
    assert.truthy(prompt:find("to Spanish", 1, true))
    assert.truthy(prompt:find("1|Malenia waits\n2|under the Haligtree", 1, true))
    assert.truthy(prompt:find(translation.SAME, 1, true))
  end)
end)

describe("parse", function()
  local texts = { "Inde, my love", "Meet me at the Terrasave roof" }

  it("maps each line of Inde's love song to its translation", function()
    local found =
      translation.parse("1|Inde, mi amor\n2| Nos vemos en la azotea de Terrasave ", texts)
    assert.same({
      ["Inde, my love"] = "Inde, mi amor",
      ["Meet me at the Terrasave roof"] = "Nos vemos en la azotea de Terrasave",
    }, found)
  end)

  it("remembers a song already in the language", function()
    assert.is_false(translation.parse("SAME\n", texts))
  end)

  it("gives up on an empty or unreadable answer", function()
    assert.is_nil(translation.parse("", texts))
    assert.is_nil(translation.parse("Sure, here is the translation!", texts))
    assert.is_nil(translation.parse("7|fuera de rango", texts))
  end)
end)

describe("of", function()
  local translations = { ["Inde, my love"] = "Inde, mi amor", ["Claire"] = "Claire" }

  it("finds the translation of the sung line", function()
    assert.equal("Inde, mi amor", translation.of(translations, " Inde, my love "))
  end)

  it("shows nothing for a missing line, a name that stays the same or a song in Spanish", function()
    assert.is_nil(translation.of(translations, "Malenia waits"))
    assert.is_nil(translation.of(translations, "Claire"))
    assert.is_nil(translation.of(false, "Inde, my love"))
    assert.is_nil(translation.of(nil, "Inde, my love"))
  end)
end)

describe("name", function()
  it("keeps one cache per song and language", function()
    local key = "claire redfield|anniversary waltz"
    assert.are_not.equal(translation.name(key, "es"), translation.name(key, "ja"))
  end)
end)
