local avatar = require("yggdrasil.voice.avatar")
local director = require("yggdrasil.voice.director")
local text = require("yggdrasil.ui.text")
local api = vim.api

describe("companion reactions", function()
  it("ships a full set of expressions for both characters", function()
    assert.equal(12, #avatar.faces)
    for _, who in ipairs({ "aelith", "shadowheart" }) do
      for _, face in ipairs(avatar.faces) do
        local path = ("images/companions/%s/%s.png"):format(who, face)
        assert.equal(1, vim.fn.filereadable(path), path)
      end
    end
    assert.equal("laughing", avatar.expression("trial_failed", "[laughing] Good!"))
    assert.equal("angry", avatar.expression("ci_failed"))
    assert.equal("neutral", avatar.expression("unknown"))
  end)
  it("keeps the face inside a stable dialogue frame as the line changes", function()
    for _, width in ipairs({ 80, 100, 140, 220 }) do
      local a = assert(avatar.layout("Ready.", width, 40, 2))
      local b = assert(avatar.layout(string.rep("One more test. ", 9), width, 40, 2))
      assert.same(a.anchor, b.anchor)
      assert.equal(a.col, b.col)
      assert.equal(a.row, b.row)
      assert.equal(2 * a.anchor.height, a.anchor.width)
      assert.equal(a.height, #a.lines)
      assert.is_true(a.anchor.row + a.anchor.height <= a.height)
      for _, row_text in ipairs(b.lines) do
        assert.is_true(#row_text:match("^ *") > b.anchor.col + b.anchor.width)
        assert.is_true(vim.fn.strdisplaywidth(row_text) <= b.width)
      end
    end
  end)
  it("leaves equal space above and below Claire's portrait", function()
    local place = assert(avatar.layout("Happy anniversary, Inde.", 100, 40, 2))
    assert.equal(1, place.anchor.row)
    assert.equal(place.anchor.row, place.height - place.anchor.row - place.anchor.height)
    assert.equal(40 - 2 - 1 - place.height - 2, place.row)
    assert.equal("", vim.trim(place.lines[1]))
    assert.equal("", vim.trim(place.lines[place.height]))
  end)
  it("grows the frame for Malenia's long dialogue without stretching the portrait", function()
    local short = assert(avatar.layout("Inde.", 100, 40, 2))
    local long = assert(avatar.layout(string.rep("Inde, my love.\n", 8) .. "Always.", 100, 40, 2))
    assert.is_true(long.height > short.height)
    assert.equal(short.anchor.width, long.anchor.width)
    assert.equal(short.anchor.height, long.anchor.height)
    assert.equal(short.row + short.height, long.row + long.height)
    assert.equal("", vim.trim(long.lines[1]))
    assert.equal("", vim.trim(long.lines[long.height]))
  end)
  it("falls back to plain dialogue on tight screens or long speeches", function()
    assert.is_nil(avatar.layout("Hey", 79, 40, 2))
    assert.is_nil(avatar.layout("Hey", 140, 12, 2))
    assert.is_nil(avatar.layout(string.rep("One more test. ", 48), 100, 40, 2))
  end)
  it("keeps each project and character's losing streak separate", function()
    local data = {}
    local ctx = { time = 12345, hour = 10, roll = 0.1, project = "a" }
    for _ = 1, 2 do
      assert.is_nil(director.advance(data, "Aelith", "trial_failed", ctx))
    end
    assert.is_truthy(director.advance(data, "Aelith", "trial_failed", ctx):find("Round three"))
    ctx.project = "b"
    assert.is_nil(director.advance(data, "Aelith", "trial_passed", ctx))
    ctx.project = "a"
    assert.is_nil(director.advance(data, "Shadowheart", "trial_passed", ctx))
    assert.is_truthy(director.advance(data, "Aelith", "trial_passed", ctx):find("STAY DOWN"))
    assert.is_nil(director.advance(data, "Aelith", "trial_passed", ctx))
    assert.equal(2, #data.gallery)
  end)
  it("remembers a victory track and caps gallery size", function()
    local data = {}
    local ctx = { time = 12345, hour = 10, roll = 0, project = "a", song = "song" }
    for _ = 1, 45 do
      director.advance(data, "Aelith", "boss_felled", ctx)
    end
    assert.is_truthy(director.advance(data, "Aelith", "song_noticed", ctx):find("victory"))
    assert.equal(40, #data.gallery)
  end)
end)

describe("shared UI", function()
  it("fits paths and combining marks in actual cells", function()
    local name = "日本語テスト長い名前ですファイル.lua"
    for limit = 0, 35 do
      assert.is_true(vim.fn.strdisplaywidth(text.fit(name, limit)) <= limit)
    end
    assert.equal("é…", text.fit("école", 2))
    assert.is_true(
      vim.fn.strdisplaywidth(require("yggdrasil.chrome.actions").fit_path(name, 16)) <= 16
    )
  end)
  it("keeps Claire's dialogue within the editor when it is resized", function()
    local voice = require("yggdrasil.voice.dialogue")
    local columns, lines = vim.o.columns, vim.o.lines
    local finish = voice.speak("Claire Redfield", string.rep("Happy anniversary, Inde. ", 10))
    vim.o.columns = 32
    vim.o.lines = 12
    api.nvim_exec_autocmds("VimResized", {})
    local config, content
    for _, win in ipairs(api.nvim_list_wins()) do
      local candidate = api.nvim_win_get_config(win)
      if candidate.zindex == 200 then
        config = candidate
        content = api.nvim_buf_get_lines(api.nvim_win_get_buf(win), 0, -1, false)
      end
    end
    local w, h = vim.o.columns, vim.o.lines
    finish()
    vim.o.columns, vim.o.lines = columns, lines
    assert.is_not_nil(config)
    assert.is_true(config.col + config.width + 2 <= w)
    assert.is_true(config.row + config.height + 2 <= h - vim.o.cmdheight)
    assert.equal("center", config.title_pos)
    for _, line in ipairs(content) do
      assert.is_true(vim.fn.strdisplaywidth(line) < config.width)
    end
  end)
  it("retains only the active dialogue and closes its portrait without changing focus", function()
    local saved = package.loaded["yggdrasil.terminal"]
    package.loaded["yggdrasil.terminal"] = {
      awaiting_images = function()
        return false
      end,
      can_draw = function()
        return false
      end,
    }
    local voice = require("yggdrasil.voice.dialogue")
    local before = #api.nvim_list_wins()
    local source = api.nvim_get_current_win()
    local old = voice.speak("Aelith", "Hello", "happy")
    local finish = voice.speak("Shadowheart", "Hello", "smug")
    old()
    assert.equal(source, api.nvim_get_current_win())
    local count = vim.fn.executable("chafa") == 1 and 2 or 1
    assert.equal(before + count, #api.nvim_list_wins())
    api.nvim_exec_autocmds("VimResized", {})
    finish()
    assert.equal(before, #api.nvim_list_wins())
    package.loaded["yggdrasil.terminal"] = saved
  end)
end)

describe("engine and workbench", function()
  it("discovers bundled skills and reports real measurements", function()
    local skills = require("yggdrasil.workbench").skills()
    for _, name in ipairs({
      "my-style",
      "code-review",
      "ticket-verify",
      "pr-fix",
      "incident-investigate",
      "release-check",
    }) do
      assert.is_true(vim.tbl_contains(skills, name))
    end
    local engine = require("yggdrasil.engine")
    engine.setup()
    engine.emit("DeferredReady", {})
    assert.is_number(engine.marks.DeferredReady)
    assert.is_truthy(table.concat(engine.report(), " "):find("DeferredReady"))
  end)
  it("retries a busy state file and merges the current data", function()
    local path = vim.fn.tempname()
    assert(vim.uv.fs_mkdir(path .. ".lock", 448))
    local ok
    require("yggdrasil.state").update(path, function(data)
      data.count = data.count + 1
      return data
    end, function(done)
      ok = done
    end)
    vim.fn.writefile({ '{"count":1}' }, path)
    vim.uv.fs_rmdir(path .. ".lock")
    assert.is_true(vim.wait(500, function()
      return ok ~= nil
    end))
    assert.is_true(ok)
    assert.equal(2, require("yggdrasil.utils").read_json_state(path).count)
    vim.fn.delete(path)
  end)
end)

describe("context and profiles", function()
  it("restores background work when leaving battery for balanced", function()
    local settings = require("yggdrasil.settings.actions")
    local original = { music = true, ci = true, full_rate = true, motion = true, drift = false }
    local battery = assert(settings.wear({}, "battery", original))
    assert.is_false(battery.switches.music)
    local balanced = assert(
      settings.wear(battery, "balanced", vim.tbl_extend("force", original, battery.switches))
    )
    assert.is_true(balanced.switches.music)
    assert.is_true(balanced.switches.ci)
    assert.is_false(balanced.switches.full_rate)
    local off = settings.take_off(balanced)
    for key, value in pairs(original) do
      assert.equal(value, off.switches[key])
    end
  end)
  it("keeps the statusline relevant while composing or reviewing", function()
    local visible = require("yggdrasil.chrome.actions").in_context
    assert.is_true(visible("branch", "terminal", "", "t"))
    assert.is_false(visible("language", "terminal", "", "t"))
    assert.is_true(visible("threads", "acwrite", "", "i"))
    assert.is_false(visible("threads", "", "lua", "i"))
    assert.is_true(visible("diff", "", "diff", "n"))
  end)
end)
