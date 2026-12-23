local sync = require("yggdrasil.music.playlist")
local actions = require("yggdrasil.music.actions.companion")
local key = "elizabeth/limgrave"
local name = "Aelith · Under the Dark Moon"
local track = { title = "Grace", artist = "Melina", album = "Limgrave", id = "123" }
local remote = { id = "p.grace", name = name, canEdit = true }
local function page(items, offset, total)
  return { data = { items = items }, meta = { offset = offset or 0, total = total or #items } }
end
local function cider(responses, calls)
  return function(cmd)
    local body = vim.fn.index(cmd, "--data")
    table.insert(
      calls,
      { url = cmd[#cmd], body = body >= 0 and vim.json.decode(cmd[body + 2]) or nil }
    )
    local result = assert(table.remove(responses, 1), "Unexpected request")
    return vim.json.encode(result) .. "\n200"
  end
end
local function saved()
  local list = { songs = {} }
  actions.edit(list, "share", track, true)
  return list
end
describe("Companion playlist sync", function()
  it("creates and seeds a Cider playlist in one request", function()
    local calls = {}
    local result = sync.perform(
      cider({ page({}), { data = { id = remote.id } } }, calls),
      key,
      saved(),
      "cider",
      false
    )
    assert.equal(remote.id, assert(result).id)
    assert.equal(name, calls[2].body.name)
    assert.same({ { id = "123", type = "songs" } }, calls[2].body.tracks)
    assert.is_true(calls[2].body.allowLibraryImport)
  end)
  it("checks all pages before appending and imports without resetting activity", function()
    local list, calls = saved(), {}
    list.songs[list.shared].wins = 2
    list.sync = { music = "A35" }
    local pages = {
      page({ remote }),
      page({ { name = "Moon", artistName = "Ranni", id = "i.moon" } }, 0, 2),
      page({ { name = "Grace", artistName = "Melina", albumName = "Limgrave" } }, 1, 2),
    }
    local result = assert(sync.perform(cider(pages, calls), key, list, "cider", false))
    assert.equal(3, #calls)
    assert.is_truthy(calls[3].url:find("offset=1", 1, true))
    sync.import(list, result.remote)
    assert.equal(2, list.songs[list.shared].wins)
    assert.equal(2, #actions.rows(list))
    local moon = actions.rows(list)[2].song
    actions.edit(list, "remove", moon, true)
    sync.visibility(list, "remove", moon)
    sync.import(list, result.remote)
    assert.equal(1, #actions.rows(list))
  end)
  it("resolves a Music recording against Cider's library before appending", function()
    local list, calls = saved(), {}
    list.songs[list.shared].id = nil
    local pages = {
      page({ remote }),
      page({}),
      page({ { name = "Grace", artistName = "Melina", albumName = "Limgrave", id = "i.grace" } }),
      { data = {} },
    }
    sync.perform(cider(pages, calls), key, list, "cider", false)
    assert.same({ { id = "i.grace", type = "library-songs" } }, calls[4].body.tracks)
  end)
  it("refuses ambiguous, missing, read only and incomplete destinations", function()
    for _, response in ipairs({
      page({ remote, remote }),
      page({}),
      page({ { name = name, id = remote.id, canEdit = false } }),
      page({}, 0, 1),
    }) do
      local list, calls = saved(), {}
      list.sync = { music = "A35" }
      assert.has_error(function()
        sync.perform(cider({ response }, calls), key, list, "cider", false)
      end)
      assert.equal(1, #calls)
    end
  end)
  it("stops after an uncertain Cider write without repeating the request", function()
    local attempts = 0
    local function run()
      attempts = attempts + 1
      if attempts == 1 then
        return vim.json.encode(page({})) .. "\n200"
      end
      return "{}\n504"
    end
    local ok, err = pcall(sync.perform, run, key, saved(), "cider", false)
    assert.is_false(ok)
    assert.is_truthy(tostring(err):find("Check playlist", 1, true))
    assert.equal(2, attempts)
  end)
  it("seeds a large collection in batches of at most one hundred songs", function()
    local list, calls = saved(), {}
    for i = 1, 100 do
      actions.edit(list, "add", { title = "Rune " .. i, artist = "Ranni", id = tostring(i) }, false)
    end
    local responses = { page({}), { data = { id = remote.id } }, { data = {} } }
    sync.perform(cider(responses, calls), key, list, "cider", false)
    assert.equal(100, #calls[2].body.tracks)
    assert.equal(1, #calls[3].body.tracks)
    assert.is_truthy(calls[3].url:find("/playlists/p.grace/tracks", 1, true))
  end)
  it("keeps Music metadata separate from the script and private memories", function()
    local list = saved()
    list.songs[list.shared].wins = 4
    local calls = {}
    local function run(cmd)
      local data = vim.json.decode(cmd[#cmd])
      assert.is_nil(cmd[5]:find(track.title, 1, true))
      table.insert(calls, data)
      return ({ find = "[]", create = '{"id":"AA"}', append = '{"skipped":0}' })[data.action]
    end
    sync.perform(run, key, list, "music", false)
    assert.equal(name, calls[2].name)
    assert.same({ title = "Grace", artist = "Melina", album = "Limgrave" }, calls[3].songs[1])
  end)
  it("plays a renamed playlist by ID without adding tracks", function()
    local list, calls = saved(), {}
    list.sync = { cider = remote.id }
    sync.perform(
      cider({ page({ { id = remote.id, name = "Inde" } }), { data = {} } }, calls),
      key,
      list,
      "cider",
      true
    )
    assert.same({ type = "playlists", id = remote.id }, calls[2].body)
  end)
  it("links Music to the existing Cider playlist by name and reports absent tracks", function()
    local list, calls = saved(), {}
    list.sync = { cider = remote.id }
    local function run(cmd)
      local data = vim.json.decode(cmd[#cmd])
      table.insert(calls, data)
      return ({
        find = '[{"name":"Aelith · Under the Dark Moon","id":"A35","canEdit":true}]',
        read = "[]",
        append = '{"skipped":1}',
      })[data.action]
    end
    local result = sync.perform(run, key, list, "music", false)
    assert.equal(name, calls[1].name)
    assert.equal("A35", calls[3].id)
    assert.equal(1, assert(result).skipped)
  end)
end)
