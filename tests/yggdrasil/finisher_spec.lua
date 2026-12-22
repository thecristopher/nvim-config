-- who a branch fights and how its PR fells them, with the clock in the test's hands
describe("a finishing move", function()
  local motion = require("yggdrasil.motion")
  local signpost = require("yggdrasil.signpost")
  local sendoff = require("yggdrasil.cinema.sendoff")
  local franchise = require("yggdrasil.franchise")
  local kept, tweens, ended, wins, size

  before_each(function()
    kept = { tween = motion.tween, enabled = motion.enabled, mechanic = franchise.mechanic }
    tweens, ended = {}, {}
    wins, size = #vim.api.nvim_list_wins(), { vim.o.columns, vim.o.lines }
    vim.o.columns, vim.o.lines = 100, 30
    rawset(motion, "enabled", function()
      return true
    end)
    rawset(motion, "tween", function(opts)
      tweens[#tweens + 1] = opts
      return { stop = function() end }
    end)
    rawset(franchise, "mechanic", function(name)
      return name == "finisher" and "fists" or kept.mechanic(name)
    end)
  end)

  after_each(function()
    motion.tween, motion.enabled = kept.tween, kept.enabled
    franchise.mechanic = kept.mechanic
    vim.o.columns, vim.o.lines = size[1], size[2]
  end)

  local function premiere(boss)
    sendoff.premiere(vim.api.nvim_get_current_buf(), {
      banner = "great",
      subtitle = "Add Inde's anniversary playlist",
      foe = { boss = boss, name = boss, health = 1, scars = { "jab" }, seed = 14 },
      on_covered = function() end,
      on_done = function(played, fought)
        ended[#ended + 1] = { played, fought }
      end,
      settles = true,
    })
  end

  for _, boss in ipairs({ "Margit", "a boss nobody drew yet" }) do
    it("fells " .. boss .. " and gives the screen back", function()
      premiere(boss)
      tweens[1].on_frame(1, 1)
      tweens[1].on_done()
      assert.is_true(vim.wait(2000, function()
        return #tweens == 2
      end))
      for step = 0, 10 do
        tweens[2].on_frame(step / 10, step / 10)
      end
      tweens[2].on_done()
      assert.same({ { true, true } }, ended)
      assert.equal(wins, #vim.api.nvim_list_wins())
      assert.is_false(signpost.traveling())
    end)
  end

  it("lands Claire's commit on a boss, and crosses the screen without one", function()
    local opts = {
      banner = "felled",
      subtitle = "Write Inde a letter",
      foe = { boss = "Margit", name = "Margit", health = 1, scars = {}, seed = 14 },
      left = 0.8,
      diff = { added = { "hug()" }, removed = {}, power = "jab" },
      on_covered = function() end,
      on_done = function(played, fought)
        ended[#ended + 1] = { played, fought or false }
      end,
      settles = true,
    }
    for _, foe in ipairs({ opts.foe, false }) do
      opts.foe, tweens = foe or nil, {}
      sendoff.strike(vim.api.nvim_get_current_buf(), opts)
      tweens[1].on_frame(1, 1)
      tweens[1].on_done()
      assert.is_true(vim.wait(2000, function()
        return #tweens == 2
      end))
      tweens[2].on_done()
    end
    assert.same({ { true, true }, { true, false } }, ended)
    assert.equal(wins, #vim.api.nvim_list_wins())
  end)

  it("ends when Malenia's terminal changes size", function()
    premiere("Margit")
    vim.o.columns = 120
    tweens[1].on_frame(0.5, 0.5)
    assert.same({ { true, true } }, ended)
    assert.equal(wins, #vim.api.nvim_list_wins())
  end)
end)

describe("a branch's boss", function()
  local boss = require("yggdrasil.boss")
  local repos = require("yggdrasil.repos")
  local utils = require("yggdrasil.utils")
  local kept, moments, fight, guard, code

  before_each(function()
    kept = {
      moment = boss.moment,
      guard = boss.guard,
      branch = repos.branch,
      system = vim.system,
      write = utils.write_state,
    }
    moments, guard = {}, "Margit"
    rawset(boss, "moment", function(_, moment)
      moments[#moments + 1] = moment
    end)
    rawset(boss, "guard", function()
      return guard
    end)
    rawset(repos, "branch", function()
      return "feature/love-notes"
    end)
    rawset(utils, "write_state", function() end)
    -- a branch just created: no upstream and no commits
    rawset(vim, "system", function(cmd, _, done)
      done(vim.tbl_contains(cmd, "rev-list") and { code = 0, stdout = "0" } or { code = 1 })
    end)
    package.loaded["yggdrasil.branch_fight"] = nil
    fight = require("yggdrasil.branch_fight")
    fight.setup()
    code = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_set_current_buf(code)
  end)

  after_each(function()
    boss.moment, boss.guard, repos.branch = kept.moment, kept.guard, kept.branch
    utils.write_state = kept.write
    rawset(vim, "system", kept.system)
    vim.api.nvim_del_augroup_by_name("yggdrasil_branch_fight")
  end)

  local function called(root)
    fight.check(root)
    vim.wait(1000, function()
      return fight.foe(root, "feature/love-notes").boss == "Margit" and #moments > 0
    end)
  end

  it("is still the one that called it out when the week moves on", function()
    called("/haligtree/letters")
    guard = "Rennala"
    assert.equal("Margit", fight.foe("/haligtree/letters", "feature/love-notes").boss)
    local name, felled = fight.pr_opened("/haligtree/letters", "feature/love-notes")
    assert.equal("Margit", felled)
    assert.is_truthy(name and name:find("Margit", 1, true))
  end)

  it("is today's, whole, on a branch without a fight", function()
    guard = "Rennala"
    local foe = fight.foe("/haligtree/none", "feature/love-notes")
    assert.same({ "Rennala", 1 }, { foe.boss, foe.health })
  end)

  it("keeps Claire's blows and her cracks for the next scene", function()
    called("/haligtree/blows")
    local first = assert(fight.strike("/haligtree/blows", "feature/love-notes", "hook"))
    local second = assert(fight.strike("/haligtree/blows", "feature/love-notes", "jab"))
    assert.same({}, first.foe.scars)
    assert.same({ "hook" }, second.foe.scars)
    assert.equal(first.left, second.foe.health)
    assert.equal(first.foe.seed, second.foe.seed)
    second.show()
    local seen = moments[#moments]
    assert.is_true(seen.to < seen.from and seen.to > 0)
  end)

  it("takes no blow on a branch without a fight", function()
    assert.is_nil(fight.strike("/haligtree/main", "main", "heavy"))
  end)

  it("keeps its bar away when the scene already showed the blow", function()
    called("/haligtree/scene")
    local before = #moments
    fight.pr_opened("/haligtree/scene", "feature/love-notes", true)
    assert.equal(before, #moments)
  end)

  it("waits for a page of code when Claire was somewhere else", function()
    local panel = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_set_current_buf(panel)
    fight.check("/haligtree/panel")
    vim.wait(200)
    assert.equal(0, #moments)
    vim.api.nvim_set_current_buf(code)
    assert.is_true(vim.wait(1000, function()
      return #moments == 1
    end))
  end)
end)
