-- the README is public, so its recordings must never reach a real account
describe("the demo settings", function()
  local kept

  local function switches()
    local found = {}
    for name, value in pairs(vim.fn.copy(vim.g)) do
      if name:find("^yggdrasil_") then
        found[name] = value
      end
    end
    return found
  end

  before_each(function()
    kept = switches()
  end)

  after_each(function()
    for name in pairs(switches()) do
      vim.g[name] = kept[name]
    end
  end)

  it("leave out whatever holds real work", function()
    dofile("docs/tapes/demo.lua")
    for _, name in ipairs({ "jira", "logins", "desk", "desktop", "claude_ui" }) do
      assert.is_false(vim.g["yggdrasil_" .. name], name)
    end
  end)
end)
