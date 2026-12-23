local lyrics = require("yggdrasil.music.actions.lyrics")
local layout = require("yggdrasil.music.actions.panel")

describe("Lyrics Studio timing", function()
  it("lights whole words at their timestamps and keeps accents intact", function()
    local lines = lyrics.parse_lrc("[00:02.00]<00:02.30>Qué <00:03.50>luna<00:04.50>")
    assert.equal("Qué luna", lines[1].text)
    assert.equal(0, lyrics.sung(lines, 1, 2.1))
    assert.equal(0.5, lyrics.sung(lines, 1, 2.5))
    assert.equal(1, lyrics.sung(lines, 1, 3.6))
    assert.equal("Qué luna", lyrics.ticker_line({ kind = "synced", lines = lines }, 2.5))
  end)
  it("shifts repeated word markers with the second chorus", function()
    local lines = lyrics.parse_lrc("[00:01][00:10]<00:01>For <00:02>Inde")
    assert.equal(0.5, lyrics.sung(lines, 2, 10.5))
  end)
  it("keeps the instrumental label when the visualizer is hidden", function()
    local view = {
      lyrics = { kind = "instrumental" },
      words = { instrumental = "Instrumental" },
      playing = true,
      eq_style = "wave",
    }
    local rows = layout.lyrics_block(view).lines
    assert.is_truthy(rows[3]:find("Instrumental"))
    assert.is_true(#vim.trim(rows[2]) > 0)
    view.eq_style = "off"
    assert.equal("", layout.lyrics_block(view).lines[2])
  end)
end)

describe("Lyrics Studio bookmarks", function()
  local track = { title = "Date", artist = "Claire Redfield", album = "For Inde" }
  local found = { lines = { { text = "" }, { text = "Moonlight", time = 9.5 } } }
  local studio, store, original, select, notify, latest, seek, read
  local names = { "music.studio", "music", "music.service", "state" }
  before_each(function()
    original, store, latest, seek = {}, {}, track, nil
    for _, name in ipairs(names) do
      original[name] = package.loaded["yggdrasil." .. name]
    end
    package.loaded["yggdrasil.music.studio"] = nil
    package.loaded["yggdrasil.music"] = {
      now_playing = function()
        return latest, "cider"
      end,
    }
    package.loaded["yggdrasil.music.service"] = {
      run = function(action, _, _, seconds)
        seek = { action, seconds }
      end,
    }
    package.loaded["yggdrasil.state"] = {
      update = function(_, change, done)
        local data, message = change(store)
        store = data
        done(true, message)
      end,
    }
    local utils = require("yggdrasil.utils")
    read = utils.read_json_state
    rawset(utils, "read_json_state", function()
      return store
    end)
    select, notify = vim.ui.select, vim.notify
    vim.notify = function() end
    studio = require("yggdrasil.music.studio")
  end)
  after_each(function()
    vim.ui.select, vim.notify = select, notify
    rawset(require("yggdrasil.utils"), "read_json_state", read)
    for _, name in ipairs(names) do
      package.loaded["yggdrasil." .. name] = original[name]
    end
  end)
  local function choose(action, saved)
    vim.ui.select = function(rows, opts, done)
      if opts.format_item then
        assert.equal("00:09  Moonlight", opts.format_item(rows[1]))
        return done(rows[1])
      end
      assert.is_true(vim.tbl_contains(rows, action))
      done(action)
    end
    studio.pick(track, "cider", found, saved)
  end
  it("keeps offsets separate by album and resets to zero", function()
    studio.adjust(track, -250)
    assert.equal(-0.25, studio.offset(track))
    assert.equal(0, studio.offset(vim.tbl_extend("force", track, { album = "Live" })))
    studio.adjust(track, 0)
    assert.equal(0, studio.offset(track))
  end)
  it("jumps to the corrected time of a saved line", function()
    studio.adjust(track, 250)
    choose("Bookmark", false)
    choose("Bookmark", false)
    choose("Jump to verse", true)
    assert.same({ "seek", 9.25 }, seek)
    choose("Remove bookmark", true)
    assert.same({}, vim.tbl_get(vim.tbl_values(store), 1, "lines"))
    assert.equal(0.25, studio.offset(track))
  end)
  it("ignores a stale selection when Malenia starts another song", function()
    latest = { title = "Moon", artist = "Malenia" }
    choose("Jump to verse", false)
    assert.is_nil(seek)
  end)
end)
