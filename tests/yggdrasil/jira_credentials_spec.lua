local credentials = require("yggdrasil.jira.actions.credentials")

local cfg = { email = "claire@terrasave.org", service = "jira-token", token_env = "CLAIRE_JIRA" }

local function everything()
  return true
end

local function nothing()
  return false
end

describe("sources", function()
  it("asks only the Keychain on Claire's Mac", function()
    local sources = credentials.sources("mac", cfg, everything)
    assert.equal(1, #sources)
    assert.same({
      "security",
      "find-generic-password",
      "-a",
      "claire@terrasave.org",
      "-s",
      "jira-token",
      "-w",
    }, sources[1].command)
  end)

  it("asks secret-tool before the variable on WSL", function()
    local sources = credentials.sources("wsl", cfg, everything)
    assert.equal("secret-tool", sources[1].command[1])
    assert.equal("CLAIRE_JIRA", sources[2].env)
  end)

  it("reads the variable where secret-tool is missing", function()
    local sources = credentials.sources("windows", cfg, nothing)
    assert.equal(1, #sources)
    assert.equal("CLAIRE_JIRA", sources[1].env)
  end)

  it("ignores a token_env that is no variable name", function()
    local wrong = { email = "leon@rpd.gov", service = "jira", token_env = "a token=" }
    assert.same({}, credentials.sources("linux", wrong, nothing))
  end)
end)

describe("missing", function()
  it("tells Inde what to set when there is nowhere to look", function()
    assert.is_truthy(credentials.missing("linux", {}):find("token_env", 1, true))
  end)

  it("never repeats what token_env holds", function()
    local sources = credentials.sources("linux", cfg, everything)
    local message = credentials.missing("linux", sources)
    assert.equal("No Jira token in secret-tool or the token_env variable.", message)
  end)
end)
