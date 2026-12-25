local prefix = "yggdrasil.voice.studio"
local studio = require(prefix)
local writer = require(prefix .. ".writer")
local tasks = require(prefix .. ".actions.writer")
local variants = require(prefix .. ".variants")
local author = require(prefix .. ".author")
local store = require(prefix .. ".store")
local approval = require("yggdrasil.approval") --[[@as table]]
local banter = require("yggdrasil.voice.banter")
local budget = require(prefix .. ".actions.budget")

describe("background dialogue", function()
  local old, region, role
  before_each(function()
    old = {
      run = author.run,
      affinity = approval.affinity,
      library = store.library,
      update = store.update_library,
      region = vim.g.yggdrasil_region,
    }
    vim.g.yggdrasil_region = "limbo"
    region = require("yggdrasil.themes").current()
    role = studio.role(region)
    store.library = function()
      return {}
    end
    approval.affinity = function()
      return 349
    end
  end)
  after_each(function()
    author.run, approval.affinity = old.run, old.affinity
    store.library, store.update_library = old.library, old.update
    vim.g.yggdrasil_region = old.region
  end)

  it("rotates every scripted moment for all three characters", function()
    for _, name in ipairs({ "limbo", "shadowfell", "limgrave" }) do
      vim.g.yggdrasil_region = name
      local spec = studio.role(require("yggdrasil.themes").current())
      local fresh = {}
      for _ = 1, math.ceil(#spec.order / tasks.MOMENTS_PER_RUN) do
        local moments = writer.plan(spec, fresh)
        assert.is_false(vim.tbl_contains(moments, "affinity_banter"))
        for _, moment in ipairs(moments) do
          fresh[moment] = { "already written" }
        end
      end
      for _, moment in ipairs(spec.order) do
        assert.truthy(fresh[moment])
      end
    end
  end)

  it("keeps a complete correction together and drops malformed pairs", function()
    local good = "[teasing] Hold me… [break] To my word. Training starts at dawn."
    local takes = tasks.parse(
      vim.json.encode({
        affinity_banter = { "Missing the pause", "[teasing] A [break] {repo}", good },
      }),
      { "affinity_banter" }
    )
    assert.equal(good, takes.affinity_banter)
  end)

  it("writes a batch offline from Fish and reuses it for text and unlocked jokes", function()
    local library = {}
    local prompt, total
    store.library = function()
      return library
    end
    store.update_library = function(change, done)
      library = change(library)
      done(true)
    end
    approval.affinity = function()
      return 350
    end
    writer.observe(role, "committed")
    author.run = function(input, done)
      prompt = input
      done({
        code = 0,
        stdout = vim.json.encode({
          committed = { "[proud] Your sword arm is improving, Cris." },
          affinity_banter = { "[flustered] You can take me… [break] To the training grounds." },
          unrequested = { "Discard me." },
        }),
      })
    end
    writer.write(role, function(n)
      total = n
    end)
    assert.equal(2, total)
    assert.truthy(prompt:find("Lifetime affinity 350", 1, true))
    assert.truthy(prompt:find("newest first: committed", 1, true))
    assert.is_nil(prompt:find(vim.fn.getcwd(), 1, true))
    assert.equal(
      "[proud] Your sword arm is improving, Cris.",
      studio.dynamic(region, "committed", {})
    )
    assert.equal("To the training grounds.", banter.pool(region)[1].reply)
    assert.is_nil(library[role.key].unrequested)
  end)

  it("preserves the real PR number and rejects an invented one", function()
    local template = region.pr_victories.Mephisto
    local line = template:gsub("{number}", "123")
    local key = variants.lookup(line, region)
    local seeds = variants.seeds(role)
    assert.equal(template, seeds[key])
    local reply = "[proud] PR {number} is up. He gets nothing."
    local parsed = tasks.parse(
      vim.json.encode({ [key] = { "PR 456 is up.", reply } }),
      { key },
      {},
      false,
      seeds
    )
    assert.equal(reply, parsed[key])
    store.library = function()
      return { [role.key] = { [key] = { reply } } }
    end
    assert.equal(
      "[proud] PR 123 is up. He gets nothing.",
      studio.dynamic(region, "pr_opened", {}, nil, line)
    )
  end)

  it("rolls the daily budget without erasing the monthly cap", function()
    local data = budget.rollover(
      { day = "2026-12-21", month = "2026-12", month_spent = 2, mode = "live" },
      "2026-12-22"
    )
    assert.equal("live", data.mode)
    assert.equal(0, budget.left_today(data, budget.limits()))
    assert.is_false((budget.paid_allowed(data, 1, budget.limits())))
    assert.is_true((budget.paid_allowed(budget.rollover(data, "2027-01-01"), 1, budget.limits())))
  end)
end)
