local pages = require("yggdrasil.pages")

local function lore(name, opt_in)
  return {
    name = name,
    title = name,
    opt_in = opt_in,
    regions = {
      {
        title = "Haligtree",
        character = "Malenia",
        palette = { base = "#0E0A0D", yellow = "#E47FAD", lavender = "#FFFFFF" },
      },
    },
  }
end

describe("palettes", function()
  it("lists every region of the franchises everyone plays", function()
    local entries = pages.palettes({ lore("Elden Ring") })
    assert.equal(1, #entries)
    assert.equal("Haligtree", entries[1].region)
    assert.equal("Malenia", entries[1].character)
    assert.equal("#E47FAD", entries[1].colors.yellow)
  end)

  it("keeps an opt in franchise off the public page", function()
    assert.same({}, pages.palettes({ lore("Inde's private world", true) }))
  end)

  it("takes only the slots the page reads", function()
    assert.is_nil(pages.palettes({ lore("Elden Ring") })[1].colors.lavender)
  end)
end)

describe("encode", function()
  it("writes JSON the page can read back", function()
    local entries = pages.palettes({ lore("Elden Ring") })
    local decoded = vim.json.decode(pages.encode(entries))
    assert.equal("Malenia", decoded[1].character)
    assert.equal("#0E0A0D", decoded[1].colors.base)
  end)
end)

describe("docs/palettes.json", function()
  it("matches the lore, run scripts/pages.sh after changing a palette", function()
    local written = table.concat(vim.fn.readfile("docs/palettes.json"), "\n") .. "\n"
    assert.equal(pages.encode(pages.palettes(pages.lores())), written)
  end)
end)
