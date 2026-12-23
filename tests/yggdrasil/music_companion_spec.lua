local actions = require("yggdrasil.music.actions.companion")
local words = require("yggdrasil.franchise.lore.elizabeth.listening")
local track = {
  title = "Anniversary",
  artist = "Claire Redfield",
  album = "For Inde",
  id = "123",
  playing = true,
}
local id = actions.key(track)

describe("Companion recordings", function()
  it("uses the existing memory gate and clears only the removed song", function()
    local list = { songs = {} }
    assert.is_false(actions.edit(list, "share", track, false))
    assert.is_nil(list.shared)
    local live = vim.tbl_extend("force", track, { album = "Live" })
    actions.edit(list, "add", live, false)
    actions.edit(list, "share", track, true)
    assert.equal(id, actions.rows(list)[1].id)
    actions.edit(list, "remove", track, true)
    assert.is_nil(list.shared)
    assert.equal("Live", actions.rows(list)[1].song.album)
  end)
  it("keeps memories and catalog IDs across players without saving playback metadata", function()
    local list = { songs = {} }
    assert.is_false(actions.remember(list, track, "passed", "2026-12-23", false))
    actions.edit(list, "add", track, false)
    assert.is_false(
      actions.remember(
        list,
        vim.tbl_extend("force", track, { playing = false }),
        "failed",
        "2026-12-23",
        false
      )
    )
    actions.remember(list, track, "commits", "2026-12-23", false)
    local copy = vim.deepcopy(track)
    copy.id = nil
    actions.edit(list, "add", copy, false)
    assert.equal("123", list.songs[id].id)
    assert.equal(1, list.songs[id].commits)
    assert.is_nil(list.songs[id].playing)
  end)
  it("keeps weekly dialogue separate from the permanent shared song", function()
    local list = { songs = {} }
    local role = { unlocked = true, words = words.limgrave, stage = "guarded" }
    actions.edit(list, "share", track, true)
    assert.equal(role.words.shared, actions.reaction(role, list, track))
    role.stage = "devoted"
    assert.equal(role.words.devoted, actions.reaction(role, list, track))
    role.unlocked = false
    assert.equal(role.words.favorite, actions.reaction(role, list, track))
  end)
  it("resolves the listening expressions for every registered music role", function()
    local avatar = require("yggdrasil.voice.avatar")
    local regions = require("yggdrasil.franchise.lore.elizabeth.regions")
    local count = 0
    for _, region in pairs(regions) do
      if words[region.name] then
        count = count + 1
        for _, face in ipairs({ "happy", "proud", "worried", "affectionate" }) do
          local file = assert(avatar.file(region.character, face))
          assert.equal(1, vim.fn.filereadable(file))
          assert.is_truthy(file:find("/" .. face .. ".png", 1, true))
        end
      end
    end
    assert.equal(4, count)
  end)
end)

describe("Companion player", function()
  local original, columns, lines, profile, dir, now, prior, globals, notes
  local modules = { "music", "music.companion", "approval", "voice.dialogue" }
  local api = vim.api
  local function text()
    return table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  end
  local function press(key)
    vim.fn.maparg(key, "n", false, true).callback()
  end
  local function event(name)
    api.nvim_exec_autocmds("User", { pattern = "Yggdrasil" .. name, data = { root = "/limgrave" } })
  end
  before_each(function()
    original, columns, lines = api.nvim_get_current_win(), vim.o.columns, vim.o.lines
    prior, globals, notes = {}, {}, {}
    for _, name in ipairs(modules) do
      prior[name] = package.loaded["yggdrasil." .. name]
    end
    for _, name in ipairs({ "region", "avatars", "music_reactions", "motion", "companion_sync" }) do
      table.insert(globals, { name, vim.g["yggdrasil_" .. name] })
    end
    vim.o.columns, vim.o.lines = 104, 34
    vim.g.yggdrasil_region = "limgrave"
    vim.g.yggdrasil_avatars = false
    vim.g.yggdrasil_motion = false
    vim.g.yggdrasil_companion_sync = false
    vim.g.yggdrasil_music_reactions = false
    now, profile = track, 1
    package.loaded["yggdrasil.music"] = {
      now_playing = function()
        return now, "cider"
      end,
    }
    package.loaded["yggdrasil.approval"] = {
      progress = function()
        return "guarded", profile
      end,
    }
    package.loaded["yggdrasil.voice.dialogue"] = {
      aside = function(_, line)
        table.insert(notes, line)
        return true
      end,
    }
    package.loaded["yggdrasil.music.companion"] = nil
    dir = vim.fn.tempname()
    local stdpath = vim.fn.stdpath
    rawset(vim.fn, "stdpath", function(kind)
      return kind == "state" and dir or stdpath(kind)
    end)
    local ok, companion = pcall(require, "yggdrasil.music.companion")
    rawset(vim.fn, "stdpath", stdpath)
    assert.is_true(ok)
    companion.setup()
  end)
  after_each(function()
    if api.nvim_get_current_win() ~= original then
      api.nvim_win_close(0, true)
    end
    api.nvim_del_augroup_by_name("YggCompanionMusic")
    api.nvim_del_user_command("CompanionMusic")
    for _, name in ipairs(modules) do
      package.loaded["yggdrasil." .. name] = prior[name]
    end
    for _, pair in ipairs(globals) do
      vim.g["yggdrasil_" .. pair[1]] = pair[2]
    end
    vim.o.columns, vim.o.lines = columns, lines
    vim.fn.delete(dir, "rf")
  end)
  it("retries a pending save on reconnect and plays the linked playlist", function()
    local system = vim.system
    local requests = {}
    local responses = {
      { code = 7 },
      { code = 0, stdout = '{"data":{"items":[]},"meta":{"offset":0,"total":0}}\n200' },
      { code = 0, stdout = '{"data":{"id":"p.grace"}}\n200' },
      {
        code = 0,
        stdout = '{"data":{"items":[{"id":"p.grace","name":"Grace","canEdit":true}]},"meta":{"offset":0,"total":1}}\n200',
      },
      { code = 0, stdout = "{}\n200" },
    }
    rawset(vim, "system", function(cmd, _, done)
      table.insert(requests, cmd[#cmd])
      done(table.remove(responses, 1) or { code = 7 })
    end)
    local ok, err = pcall(function()
      vim.g.yggdrasil_companion_sync = true
      vim.cmd("CompanionMusic")
      press("a")
      assert.is_true(vim.wait(1000, function()
        return text():find("Pending") ~= nil
      end))
      event("MusicChanged")
      assert.is_true(vim.wait(1000, function()
        return text():find("Synced") ~= nil
      end))
      press("P")
      assert.is_true(vim.wait(1000, function()
        return #requests == 5
      end))
      assert.is_truthy(requests[5]:find("playback/play-collection", 1, true))
      press("q")
    end)
    rawset(vim, "system", system)
    assert.is_true(ok, tostring(err))
  end)
  it("remembers recovery and isolates the shared song through a round trip", function()
    vim.cmd("CompanionMusic")
    press("a")
    event("TrialFailed")
    assert.is_truthy(text():find("lost a round", 1, true))
    event("TrialPassed")
    event("Committed")
    event("Published")
    assert.is_truthy(text():find("rematch", 1, true))
    press("o")
    vim.o.columns = 46
    api.nvim_exec_autocmds("VimResized", {})
    assert.is_truthy(text():find("W 1  L 1  Commits 1  PRs 1", 1, true))
    for _, region in ipairs({ "limbo", "shadowfell", "westview", "limgrave" }) do
      vim.g.yggdrasil_region = region
      event("RegionSettled")
      assert.equal(original, api.nvim_get_current_win())
      vim.cmd("CompanionMusic")
      assert.equal(region == "limgrave", text():find("♥", 1, true) ~= nil)
    end
    press("q")
  end)
  it("stays quiet by default and limits opted in reactions to saved songs", function()
    vim.cmd("CompanionMusic")
    press("a")
    press("q")
    event("MusicChanged")
    assert.equal(0, #notes)
    vim.g.yggdrasil_music_reactions = true
    for _ = 1, 2 do
      now = vim.tbl_extend("force", track, { title = "Moonlight" })
      event("MusicChanged")
      now = track
      event("MusicChanged")
    end
    assert.same({ words.limgrave.favorite }, notes)
  end)
end)
