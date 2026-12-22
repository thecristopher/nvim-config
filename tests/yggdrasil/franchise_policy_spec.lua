local actions = require("yggdrasil.franchise.actions")

-- worlds that only exist for these specs, each one a folder like any other franchise
local WORLDS = { haligtree = "", terrasave = "", velvet = ", opt_in = true" }

local function build_worlds()
  local root = vim.fn.tempname()
  for name, extra in pairs(WORLDS) do
    local folder = root .. "/lua/yggdrasil/franchise/lore/" .. name
    vim.fn.mkdir(folder, "p")
    local lore = ('return { name = "%s", title = "%s"%s }'):format(name, name, extra)
    vim.fn.writefile({ lore }, folder .. "/init.lua")
  end
  return root
end

describe("franchise policy", function()
  local worlds = build_worlds()
  local opted, enabled, pinned, franchise, season, rotation

  before_each(function()
    vim.opt.rtp:append(worlds)
    opted, enabled = vim.g.yggdrasil_opt_in, vim.g.yggdrasil_franchises
    pinned = vim.g.yggdrasil_franchise
    franchise = package.loaded["yggdrasil.franchise"]
    season = package.loaded["yggdrasil.season"]
    rotation = vim.g.yggdrasil_rotation
    vim.g.yggdrasil_opt_in = { "elizabeth" }
    vim.g.yggdrasil_franchises = { "elizabeth" }
    vim.g.yggdrasil_franchise = nil
    package.loaded["yggdrasil.franchise"] = nil
    actions.rediscover()
  end)

  after_each(function()
    vim.opt.rtp:remove(worlds)
    for name in pairs(WORLDS) do
      package.loaded["yggdrasil.franchise.lore." .. name] = nil
    end
    vim.g.yggdrasil_opt_in, vim.g.yggdrasil_franchises = opted, enabled
    vim.g.yggdrasil_franchise = pinned
    package.loaded["yggdrasil.franchise"] = franchise
    package.loaded["yggdrasil.season"] = season
    vim.g.yggdrasil_rotation = rotation
    actions.rediscover()
  end)

  it("keeps Aelith's world as the only selectable franchise", function()
    assert.same({ "elizabeth" }, actions.names())
    assert.equal("elizabeth", actions.resolve("haligtree"))
    assert.equal("elizabeth", actions.resolve(nil))
  end)

  it("preserves Malenia's disabled lore for inspection", function()
    assert.is_true(vim.tbl_contains(actions.all_names(), "haligtree"))
    assert.equal("haligtree", actions.lore("haligtree").name)
  end)

  it("updates the cached selection when Claire's allowlist changes", function()
    actions.names()
    vim.g.yggdrasil_franchises = { "terrasave" }
    assert.same({ "terrasave" }, actions.names())
    assert.equal("terrasave", actions.resolve(nil))
  end)

  it("requires an opt in even when Inde's franchise is allowed", function()
    vim.g.yggdrasil_franchises = { "velvet" }
    vim.g.yggdrasil_opt_in = nil
    assert.has_error(function()
      actions.names()
    end, "No playable franchises. Check yggdrasil_franchises and yggdrasil_opt_in")
  end)

  it("rejects an empty allowlist instead of reviving Malenia's franchise", function()
    vim.g.yggdrasil_franchises = {}
    assert.has_error(function()
      actions.names()
    end, "yggdrasil_franchises must be a nonempty list of franchise names")
  end)

  it("rejects malformed and unknown names in Claire's policy", function()
    for _, value in ipairs({ "terrasave", { "umbrella" }, { world = "terrasave" } }) do
      vim.g.yggdrasil_franchises = value
      assert.has_error(function()
        actions.names()
      end)
    end
  end)

  it("rejects an empty explicit rotation for Malenia", function()
    assert.has_error(function()
      actions.of_the_week({ year = 2026, month = 12, day = 21 }, {})
    end, "No playable franchises for the weekly rotation")
  end)

  it("ignores Claire's saved choice after her franchise is disabled", function()
    assert.is_nil(actions.choice_for("2026-12-21 terrasave", "2026-12-21"))
  end)

  it("keeps Aelith selected when a pin names a disabled franchise", function()
    vim.g.yggdrasil_franchise = "haligtree"
    assert.equal("elizabeth", require("yggdrasil.franchise").name())
  end)

  it("does not let a season bring Claire's disabled world back", function()
    package.loaded["yggdrasil.season"] = {
      franchise = function()
        return "terrasave"
      end,
    }
    assert.equal("elizabeth", require("yggdrasil.franchise").name())
  end)

  it("drops a cached world when Malenia changes the policy", function()
    local current = require("yggdrasil.franchise")
    assert.equal("elizabeth", current.name())
    vim.g.yggdrasil_franchises = { "haligtree" }
    assert.equal("haligtree", current.name())
  end)

  it("ignores Claire's weekly turn when her franchise is disabled", function()
    vim.g.yggdrasil_rotation = { "terrasave/rooftop" }
    assert.is_nil(require("yggdrasil.franchise").rotation())
  end)

  it("does not announce a switch to Claire's disabled franchise", function()
    local notices, events = {}, 0
    local notify = vim.notify
    local group = vim.api.nvim_create_augroup("YggPolicySpec", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "YggdrasilFranchise",
      callback = function()
        events = events + 1
      end,
    })
    vim.notify = function(message)
      notices[#notices + 1] = message
    end
    local ok, err = pcall(require("yggdrasil.franchise").switch, "terrasave")
    vim.notify = notify
    vim.api.nvim_del_augroup_by_id(group)
    assert.is_true(ok, err)
    assert.equal(0, events)
    assert.same({ "Franchise unavailable: terrasave" }, notices)
  end)
end)
