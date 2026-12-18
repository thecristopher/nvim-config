local actions = require("yggdrasil.reviews.actions")

local function gh(prs)
  return vim.json.encode(prs)
end

local inde_pr = {
  number = 12,
  title = "Anniversary playlist",
  repository = { nameWithOwner = "terrasave/love-notes" },
  url = "https://github.com/terrasave/love-notes/pull/12",
  author = { login = "inde" },
  isDraft = false,
}

describe("parse", function()
  it("reads the PR Inde asked Claire to review", function()
    local prs = assert(actions.parse(gh({ inde_pr })))
    assert.same({
      number = 12,
      title = "Anniversary playlist",
      repo = "terrasave/love-notes",
      url = "https://github.com/terrasave/love-notes/pull/12",
      author = "inde",
      draft = false,
    }, prs[1])
  end)

  it("gives nil when gh did not answer JSON", function()
    assert.is_nil(actions.parse("HTTP 502"))
  end)
end)

describe("fresh", function()
  it("brings nothing on the first answer, those requests were already waiting", function()
    assert.same({}, actions.fresh(nil, { { url = "a" } }))
  end)

  it("finds the request Malenia just sent", function()
    local fresh = actions.fresh({ { url = "a" } }, { { url = "a" }, { url = "b" } })
    assert.same({ { url = "b" } }, fresh)
  end)

  it("brings nothing when gh failed", function()
    assert.same({}, actions.fresh({ { url = "a" } }, nil))
  end)
end)

describe("label", function()
  it("stays empty while nothing waits", function()
    assert.equal("", actions.label({}))
    assert.equal("", actions.label(nil))
  end)

  it("counts what waits", function()
    assert.equal(actions.GLYPH .. " 2", actions.label({ {}, {} }))
  end)
end)

describe("row", function()
  it("names the repo, the PR and who asks", function()
    local pr = assert(actions.parse(gh({ inde_pr })))[1]
    assert.equal("love-notes#12 Anniversary playlist  ·  inde", actions.row(pr))
  end)
end)
