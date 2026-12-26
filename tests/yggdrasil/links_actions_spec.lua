local actions = require("yggdrasil.links.actions")

local VITE_LOCAL = "  ➜  Local:   http://localhost:5173/"

describe("links_in", function()
  it("finds the portfolio Claire is building for Inde", function()
    assert.same(
      { { url = "http://localhost:5173/", first = 17, last = 38 } },
      actions.links_in(VITE_LOCAL)
    )
  end)

  it("leaves the period after Malenia's love letter link out", function()
    local links = actions.links_in("Read it at https://haligtree.co/letters/inde.")
    assert.equal("https://haligtree.co/letters/inde", links[1].url)
  end)

  it("finds nothing in a plain line", function()
    assert.same({}, actions.links_in("press h + enter to show help"))
  end)
end)

describe("url_at", function()
  it("opens the link Leon clicked on, past the multibyte arrow", function()
    assert.equal("http://localhost:5173/", actions.url_at(VITE_LOCAL, 30))
  end)

  it("opens nothing when the click lands on the label", function()
    assert.is_nil(actions.url_at(VITE_LOCAL, 8))
  end)
end)

describe("link_at", function()
  it("includes the Markdown section when Claire clicks the fragment", function()
    local link = actions.link_at("(docs/guia.md#música)", 17)
    assert.same({ path = "docs/guia.md", anchor = "música", first = 2, last = 21 }, link)
  end)

  it("keeps the fragment of a web link in the URL", function()
    local url = "https://example.com/guide.md#instinct"
    assert.equal(url, actions.link_at(url, #url).url)
  end)

  it("tells where the link Ada hovers starts and ends", function()
    assert.same(
      { url = "http://localhost:5173/", first = 17, last = 38 },
      actions.link_at(VITE_LOCAL, 17)
    )
  end)
end)

describe("last_url", function()
  it("picks the newest link of the anniversary playlist server", function()
    local lines = {
      "Playlist at http://localhost:3000/claire",
      "restarted",
      "Playlist at http://localhost:3001/inde",
      "",
    }
    assert.equal("http://localhost:3001/inde", actions.last_url(lines))
  end)

  it("returns nil when Wesker printed no links", function()
    assert.is_nil(actions.last_url({ "yarn run v1.22.22", "$ vite" }))
  end)
end)

describe("file references", function()
  it("finds the file and line Claude points Claire to", function()
    local links = actions.links_in("Fixed in `lua/yggdrasil/btb/init.lua:42`, take a look")
    assert.same({ { path = "lua/yggdrasil/btb/init.lua", row = 42, first = 11, last = 39 } }, links)
  end)

  it("reads the column after the line when there is one", function()
    local link = actions.link_at("see /tmp/inde.lua:7:3", 6)
    assert.same({ path = "/tmp/inde.lua", row = 7, col = 3, first = 5, last = 21 }, link)
  end)

  it("takes a bare file with no line too, like Malenia's README.md", function()
    assert.same(
      { path = "README.md", first = 8, last = 16 },
      actions.link_at("Update README.md.", 9)
    )
  end)

  it("leaves the paths inside a url to the url", function()
    local links = actions.links_in("PR at https://github.com/leon/raccoon/pull/27.diff")
    assert.equal(1, #links)
    assert.equal("https://github.com/leon/raccoon/pull/27.diff", links[1].url)
  end)

  it("skips an email, it is not a file Ada can open", function()
    assert.same({}, actions.links_in("write to ada@wong.com"))
  end)

  it("keeps the urls and the files in the order they were printed", function()
    local links = actions.links_in("plugins/ui.lua:63 and http://localhost:5173/")
    assert.equal("plugins/ui.lua", links[1].path)
    assert.equal("http://localhost:5173/", links[2].url)
  end)

  it("never offers a file as the last url", function()
    assert.is_nil(actions.last_url({ "Edited lua/yggdrasil/links/init.lua:12" }))
  end)
end)

describe("resolve", function()
  it("puts a relative path under the terminal's folder", function()
    assert.equal("/repo/lua/a.lua", actions.resolve("lua/a.lua", "/repo"))
  end)

  it("keeps an absolute path", function()
    assert.equal("/tmp/claire.md", actions.resolve("/tmp/claire.md", "/repo"))
  end)

  it("expands the home folder", function()
    assert.equal(vim.fs.normalize("~/notes.md"), actions.resolve("~/notes.md", "/repo"))
  end)
end)

describe("parentheses", function()
  it("keeps the parenthesis a wiki page name opened", function()
    local line = "lore at https://en.wikipedia.org/wiki/Malenia_(Elden_Ring) tonight"
    assert.equal(
      "https://en.wikipedia.org/wiki/Malenia_(Elden_Ring)",
      actions.links_in(line)[1].url
    )
  end)

  it("leaves out the parenthesis that closes Claire's aside", function()
    assert.equal("http://localhost:3000", actions.links_in("(see http://localhost:3000)")[1].url)
  end)

  it("leaves out a markdown link's closing parenthesis", function()
    local line = "[the PR](https://github.com/claire/love-letters/pull/12)"
    assert.equal("https://github.com/claire/love-letters/pull/12", actions.links_in(line)[1].url)
  end)
end)

describe("wrapped urls", function()
  local width = 20
  local lines = {
    "Open this link:",
    "https://claude.ai/oa",
    "uth/inde?code=love",
    "and come back here",
  }

  it("joins the lines a terminal wrapped a long url over", function()
    assert.equal("https://claude.ai/oauth/inde?code=love", actions.logical_line(lines, 3, width))
  end)

  it("opens the whole url from its first line", function()
    assert.equal(
      "https://claude.ai/oauth/inde?code=love",
      actions.url_across_lines(lines, 2, 3, width)
    )
  end)

  it("opens the whole url from the line it ran on into", function()
    assert.equal(
      "https://claude.ai/oauth/inde?code=love",
      actions.url_across_lines(lines, 3, 5, width)
    )
  end)

  it("takes a line alone when the width is unknown", function()
    assert.equal("https://claude.ai/oa", actions.url_across_lines(lines, 2, 3, nil))
  end)

  it("gives Malenia's last link back whole", function()
    local printed = { "server ready", "https://haligtree.d", "ev/garden", "" }
    assert.equal("https://haligtree.dev/garden", actions.last_url(printed, 19))
  end)
end)

describe("urls_in", function()
  it("finds every url in Claire's note with where it sits", function()
    local line = "Dinner at https://terrasave.org/dates then https://haligtree.co/inde."
    assert.same({
      { url = "https://terrasave.org/dates", first = 11, last = 37 },
      { url = "https://haligtree.co/inde", first = 44, last = 68 },
    }, actions.urls_in(line))
  end)

  it("finds nothing in a line of plain prose", function()
    assert.same({}, actions.urls_in("Malenia waits by the Haligtree"))
  end)
end)

describe("url_link_at", function()
  local line = "see lua/love.lua or https://haligtree.co/letters"

  it("opens the url under the mouse in any buffer", function()
    assert.equal("https://haligtree.co/letters", (actions.url_link_at(line, 25) or {}).url)
  end)

  it("leaves a file reference alone, it is code outside a terminal", function()
    assert.is_nil(actions.url_link_at(line, 8))
  end)
end)

describe("terminal_folder", function()
  it("reads where Claire's terminal was started", function()
    assert.equal("/haligtree", actions.terminal_folder("term:///haligtree//4242:/bin/zsh"))
  end)

  it("opens the home folder", function()
    local folder = actions.terminal_folder("term://~/letters//7:claude")
    assert.equal(vim.fs.normalize("~/letters"), folder)
  end)

  it("knows nothing about a file", function()
    assert.is_nil(actions.terminal_folder("/haligtree/letter.txt"))
  end)
end)
