local audit = require("yggdrasil.plugin_audit.actions")
local first, second = ("a"):rep(40), ("b"):rep(40)

describe("Plugin pins", function()
  it("reads detached, loose and packed references", function()
    assert.equal(
      first,
      audit.head(function(p)
        return p == "HEAD" and first or nil
      end)
    )
    local files = { HEAD = "ref: refs/heads/main", ["refs/heads/main"] = second }
    assert.equal(
      second,
      audit.head(function(p)
        return files[p]
      end)
    )
    files["refs/heads/main"] = nil
    files["packed-refs"] = "# packed\n" .. first .. " refs/heads/main"
    assert.equal(
      first,
      audit.head(function(p)
        return files[p]
      end)
    )
    files.HEAD = "ref: refs/../outside"
    assert.is_nil(audit.head(function(p)
      return files[p]
    end))
  end)
  it("classifies the active specs and orphan locks without fetching", function()
    local rows = audit.rows({
      a = { _ = { installed = true, loaded = {} }, dir = "a" },
      b = { _ = { installed = true }, dir = "b" },
      c = { _ = { installed = false } },
      d = { _ = { installed = true }, dir = "d" },
    }, { a = { commit = first }, b = { commit = first }, e = { commit = second } }, function(
      plugin
    )
      return plugin.dir == "a" and first or second
    end)
    assert.equal("matched", rows[1].status)
    assert.is_true(rows[1].loaded)
    assert.equal("drift", rows[2].status)
    assert.equal("not installed", rows[3].status)
    assert.equal("unpinned", rows[4].status)
    assert.equal("lock only", rows[5].status)
  end)
end)
