local curl = require("yggdrasil.utils.curl")

describe("a curl config", function()
  it("writes each header on its own line", function()
    assert.equal(
      'header = "apptoken: inde"\nheader = "apitoken: inde"\n',
      curl.config({ "apptoken: inde", "apitoken: inde" })
    )
  end)

  it("escapes the quotes of Claire's letter", function()
    assert.equal(
      'data-binary = "{\\"to\\":\\"Inde\\\\n\\"}"\n',
      curl.config({}, '{"to":"Inde\\n"}')
    )
  end)

  it("never lets a header bring another one", function()
    assert.equal('header = "a: 1b: 2"\n', curl.config({ "a: 1\r\nb: 2" }))
  end)
end)
