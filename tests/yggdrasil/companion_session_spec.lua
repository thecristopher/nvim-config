local director = require("yggdrasil.voice.director")
local stories = require("yggdrasil.voice.continuity")
local provider = require("yggdrasil.git.provider")
local ci = require("yggdrasil.ci.actions")
local panel = require("yggdrasil.music.actions.panel")
describe("companion continuity", function()
  it("keeps matching scene keys and usable voice cues for both companions", function()
    local scenes = require("yggdrasil.franchise.lore.elizabeth.scenes")
    local check = require("yggdrasil.voice.studio.actions.check")
    for hero, lines in pairs(scenes) do
      local other = hero == "Shadowheart" and scenes.Aelith or scenes.Shadowheart
      for key, line in pairs(lines) do
        assert.is_truthy(other[key])
        assert.is_true(check.markup_ok(line), key)
        assert.is_true(check.holes_ok(line, "editor_idle"), key)
        assert.is_true(line ~= other[key])
      end
    end
  end)
  it("allocates 55, 25, 12, 6 and 2 slots", function()
    local counts = {}
    for i = 0, 99 do
      local key = stories.rarity(i / 100)
      counts[key] = (counts[key] or 0) + 1
    end
    assert.same({ common = 55, unusual = 25, rare = 12, epic = 6, legendary = 2 }, counts)
  end)
  it("remembers the same failing case after a victory and isolates moods", function()
    local data = {}
    local ctx = { project = "p", failed_case = "a", time = 1, hour = 12 }
    local function step(moment)
      return director.advance(data, "Aelith", moment, ctx)
    end
    step("trial_failed")
    ctx.time = 86402
    assert.equal(stories.line("Aelith", "long_fight"), step("trial_passed"))
    assert.equal(stories.line("Aelith", "regression"), step("trial_failed"))
    director.advance(data, "Shadowheart", "editor_done", ctx)
    assert.equal("focused", stories.mood(data.roles.Aelith, ctx))
    assert.equal("proud", stories.mood(data.roles.Shadowheart, ctx))
    ctx.time = ctx.time + 1801
    assert.equal("relaxed", stories.mood(data.roles.Aelith, ctx))
  end)
  it("preserves the greeting, advances once per day and unlocks a reply", function()
    local data = {}
    local function morning(day, name)
      return director.advance(
        data,
        name or "Aelith",
        "morning",
        { time = 86400 * day, day = tostring(day) }
      )
    end
    assert.is_nil(morning(1))
    assert.equal(stories.line("Aelith", "page1"), morning(2))
    assert.is_nil(morning(2))
    morning(3)
    morning(4)
    morning(5, "Shadowheart")
    assert.equal(stories.line("Shadowheart", "margin1"), morning(6, "Shadowheart"))
  end)
  it("keeps legendary asides unique and remembers the other listener", function()
    local data = {}
    local ctx = { time = 1, roll = 0.99, song = "hash", hour = 10 }
    local function play(hero, moment)
      return director.advance(data, hero, moment, ctx)
    end
    assert.equal(stories.line("Aelith", "aside_legendary"), play("Aelith", "editor_idle"))
    assert.equal("legendary", data.gallery[1].rarity)
    assert.equal(stories.line("Aelith", "relaxed"), play("Aelith", "editor_idle"))
    assert.is_nil(play("Aelith", "editor_idle"))
    play("Aelith", "song_noticed")
    assert.equal(stories.line("Shadowheart", "shared_song"), play("Shadowheart", "song_noticed"))
  end)
end)
describe("music and portrait controls", function()
  it("keeps paused bars still and clears both visualizer rows", function()
    assert.same(panel.equalizer(10, false), panel.equalizer(20, false, "wave"))
    assert.is_false(vim.deep_equal(panel.equalizer(10, true), panel.equalizer(10, true, "wave")))
    assert.same(
      { lines = { "", "" }, marks = {} },
      panel.equalizer_rows({ playing = true }, 20, "off")
    )
  end)
  it("counts hits, misses and evictions independently of preload probes", function()
    local cache = require("yggdrasil.hud.actions.cache").new(1, 5)
    cache.set("a", "one")
    cache.get("a")
    cache.get("b")
    cache.set("b", "two")
    assert.is_false(cache.has("a"))
    assert.same({ count = 1, bytes = 3, hits = 1, misses = 1, evictions = 1 }, cache.stats())
  end)
end)
describe("Git routing", function()
  it("only associates the published revision on that branch and repository", function()
    local pub = { root = "repo", branch = "topic", head = "abc" }
    assert.is_true(ci.matches(pub, "repo", "topic", { sha = "abc" }))
    assert.is_false(ci.matches(pub, "repo", "topic", { sha = "xyz" }))
    assert.is_false(ci.matches(pub, "repo", "other", { sha = "abc" }))
    assert.is_false(ci.matches(pub, "fork", "topic", { sha = "abc" }))
  end)
  local select, system, setting
  before_each(function()
    select, system, setting = vim.ui.select, vim.system, vim.g.yggdrasil_git_provider
  end)
  after_each(function()
    vim.ui.select, vim.system, vim.g.yggdrasil_git_provider = select, system, setting
  end)
  it("pins the choice through rewrites and honors cancellation", function()
    vim.g.yggdrasil_git_provider = { pr = "ask" }
    local ctx = {}
    vim.ui.select = function(_, _, done)
      done("codex")
    end
    provider.choose(ctx, "pr", function(ok)
      assert.is_true(ok)
    end)
    vim.ui.select = function(_, _, done)
      done(nil)
    end
    provider.choose(ctx, "pr", function(ok)
      assert.is_true(ok)
    end)
    assert.equal("codex", ctx.provider)
    assert.equal("claude", provider.get("review"))
    provider.choose({}, "pr", function(ok)
      assert.is_false(ok)
    end)
  end)
  it("takes the final message only and removes the temporary file", function()
    local response, path, argv, options
    rawset(vim, "system", function(cmd, opts, done)
      -- a late call from another module has no answer file, and writing there would hit a real one
      if not vim.tbl_contains(cmd, "read-only") then
        return
      end
      argv, options = cmd, opts
      path = cmd[#cmd - 1]
      vim.fn.writefile({ "message" }, path)
      done({ code = 0, stdout = "trace" })
    end)
    provider.run({ provider = "codex", root = "repo" }, "content", function(r)
      response = r
    end)
    assert.is_true(vim.wait(500, function()
      return response ~= nil
    end))
    assert.equal("message", response.stdout)
    assert.equal(0, vim.fn.filereadable(path))
    assert.equal("repo", options.cwd)
    assert.is_truthy(options.stdin:find("content"))
    assert.is_true(vim.tbl_contains(argv, "read-only"))
    assert.is_false(vim.tbl_contains(argv, "content"))
  end)
end)
