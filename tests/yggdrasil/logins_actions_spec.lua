local actions = require("yggdrasil.logins.actions")

local NOW = 1800000000
local HOUR = 3600

local haligtree_sso = {
  name = "Haligtree SSO",
  check = { "aws", "sts", "get-caller-identity", "--profile", "malenia" },
  login = { "aws", "sso", "login", "--profile", "malenia" },
}

local love_notes_registry = {
  name = "Love notes registry",
  login = { "npm", "login", "--registry", "https://notes.graceful.love" },
  every_hours = 11,
  after = { "Haligtree SSO" },
}

describe("normalize", function()
  it("keeps Malenia's SSO and Inde's registry in order", function()
    local logins, problems = actions.normalize({ haligtree_sso, love_notes_registry })
    assert.same({ haligtree_sso, love_notes_registry }, logins)
    assert.same({}, problems)
  end)

  it("gives nothing when no login is configured", function()
    assert.same({}, (actions.normalize(nil)))
    assert.same({}, (actions.normalize(false)))
  end)

  it("leaves out Claire's login written as a string and says why", function()
    local logins, problems = actions.normalize({ { name = "Terrasave", login = "aws sso login" } })
    assert.same({}, logins)
    assert.same({ "Terrasave has no login command list" }, problems)
  end)

  it("leaves out a login with no name", function()
    local _, problems = actions.normalize({ { login = { "true" } } })
    assert.same({ "login 1 has no name" }, problems)
  end)
end)

local function living(pid)
  return pid == 7
end

describe("locked", function()
  it("never holds for an nvim that died", function()
    assert.is_true(actions.locked({ busy_until = NOW + 60, pid = 7 }, NOW, living))
    assert.is_false(actions.locked({ busy_until = NOW + 60, pid = 8 }, NOW, living))
  end)

  it("holds while another nvim is still logging in", function()
    assert.is_true(actions.locked({ busy_until = NOW + 60 }, NOW, living))
  end)

  it("lets go once the lock expired or was never taken", function()
    assert.is_false(actions.locked({ busy_until = NOW - 1 }, NOW, living))
    assert.is_false(actions.locked({}, NOW, living))
    assert.is_false(actions.locked(nil, NOW, living))
  end)
end)

describe("logins cut halfway", function()
  it("wait for somebody once Claire's nvim closed or died, not after a clean end", function()
    local state = actions.claimed({ last = {} }, 7, NOW)
    assert.is_false(actions.abandoned(state, living))
    assert.is_true(actions.abandoned(actions.claimed({}, 8, NOW), living))
    assert.is_true(actions.abandoned(assert(actions.released(state, 7, true)), living))
    assert.is_false(actions.abandoned(assert(actions.released(state, 7)), living))
  end)

  it("never let go of a lock Malenia's nvim took", function()
    assert.is_nil(actions.released({ pid = 7 }, 8))
  end)
end)

describe("last_line", function()
  it("keeps what the command said last, without its colors", function()
    assert.equal(
      "Token expired",
      actions.last_line("Opening the gate\n\27[31mToken expired\27[0m\n\n")
    )
    assert.is_nil(actions.last_line("\n"))
    assert.is_nil(actions.last_line(nil))
  end)
end)

describe("due", function()
  it("skips the registry Inde logged into three hours ago", function()
    local record = { at = NOW - 3 * HOUR, ok = true }
    assert.is_false(actions.due(love_notes_registry, record, NOW))
  end)

  it("runs the registry again after eleven hours", function()
    local record = { at = NOW - 11 * HOUR, ok = true }
    assert.is_true(actions.due(love_notes_registry, record, NOW))
  end)

  it("runs it again right away when the last try failed", function()
    local record = { at = NOW - 60, ok = false }
    assert.is_true(actions.due(love_notes_registry, record, NOW))
  end)

  it("always runs a login with no every_hours, its check decides", function()
    assert.is_true(actions.due(haligtree_sso, { at = NOW, ok = true }, NOW))
  end)
end)

describe("blocked_by", function()
  it("blocks the registry when Malenia's SSO failed", function()
    local failed = { ["Haligtree SSO"] = true }
    assert.equals("Haligtree SSO", actions.blocked_by(love_notes_registry, failed))
  end)

  it("lets the registry run when the SSO holds", function()
    assert.is_nil(actions.blocked_by(love_notes_registry, {}))
  end)
end)

describe("ago", function()
  it("reads minutes, hours and days", function()
    assert.equals("5m", actions.ago(5 * 60))
    assert.equals("3h", actions.ago(3 * HOUR))
    assert.equals("2d", actions.ago(2 * 24 * HOUR))
  end)
end)

describe("rows", function()
  it("says why Inde's registry failed", function()
    local last = { ["Love notes registry"] = { at = NOW - HOUR, ok = false } }
    assert.same(
      { "Love notes registry: failed 1h ago, Token expired" },
      actions.rows(
        { love_notes_registry },
        last,
        NOW,
        { ["Love notes registry"] = "Token expired" }
      )
    )
  end)

  it("tells how each login of the anniversary morning went", function()
    local last = {
      ["Haligtree SSO"] = { at = NOW - 2 * HOUR, ok = true },
    }
    assert.same({
      "Haligtree SSO: ok 2h ago",
      "Love notes registry: not yet",
    }, actions.rows({ haligtree_sso, love_notes_registry }, last, NOW))
  end)
end)

describe("failed", function()
  it("names only the logins whose last try failed", function()
    local last = {
      ["Haligtree SSO"] = { at = NOW, ok = true },
      ["Love notes registry"] = { at = NOW, ok = false },
    }
    local names = actions.failed({ haligtree_sso, love_notes_registry }, last)
    assert.same({ "Love notes registry" }, names)
  end)
end)
