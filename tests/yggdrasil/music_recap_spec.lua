local recap = require("yggdrasil.music.recap")
local listening = require("yggdrasil.music.actions.listening")
local stats = require("yggdrasil.music.actions.recap")
local report = require("yggdrasil.music.report")
local claire = { artist = "Claire Redfield", title = "Anniversary", playing = true }
local inde = { artist = "Inde Navarrete", title = "Moonlight", playing = true }
local function sample(at, track, extra)
  return vim.tbl_extend("force", {
    at = at,
    track = track,
    id = "a",
    month = "2026-12",
    hour = 22,
    source = "music",
    key = track.title,
  }, extra or {})
end

describe("Wrapped listening sessions", function()
  local data, clock
  before_each(function()
    data = {}
    clock = listening.new(function(batch)
      recap.add(data, batch.month, batch.id, "ms", batch.track, batch)
    end)
  end)
  it("keeps one session across songs and recap opens", function()
    clock.observe(sample(0, claire))
    clock.observe(sample(3000, claire))
    clock.flush()
    clock.observe(sample(6000, inde, { hour = 6 }))
    clock.observe(sample(9000, inde, { hour = 6 }))
    clock.observe(nil)
    local totals, songs = recap.summary(data, "2026")
    assert.equal(9000, totals.ms)
    assert.equal(9000, totals.longest)
    assert.equal(6000, totals.night)
    assert.equal(1, totals.sessions)
    assert.equal(6000, songs[1].ms)
    assert.equal(3000, songs[2].ms)
  end)
  it("drops unobserved time after focus loss, pauses and long gaps", function()
    for _, at in ipairs({ 0, 3000 }) do
      clock.observe(sample(at, claire))
    end
    clock.observe(nil)
    for _, at in ipairs({ 6000, 9000, 50000, 53000 }) do
      clock.observe(sample(at, claire))
    end
    clock.flush()
    local totals = recap.summary(data, "2026")
    assert.equal(9000, totals.ms)
    assert.equal(3, totals.sessions)
    assert.equal(3000, totals.longest)
  end)
  it("splits at project, month and player boundaries", function()
    clock.observe(sample(0, claire, { month = "2026-11" }))
    clock.observe(sample(3000, claire))
    clock.observe(sample(6000, claire, { source = "cider" }))
    clock.observe(sample(9000, claire, { id = "b" }))
    clock.observe(sample(12000, claire, { id = "b" }))
    clock.flush()
    assert.equal(0, recap.summary(data, "2026", "a").ms)
    assert.equal(3000, recap.summary(data, "2026-12", "b").ms)
  end)
  it("persists a minute in one batch without creating a play", function()
    for i = 0, 20 do
      clock.observe(sample(i * 3000, claire))
    end
    local totals = recap.summary(data, "2026")
    assert.equal(60000, totals.ms)
    assert.equal(0, totals.plays)
    assert.equal(1, totals.sessions)
  end)
end)

describe("Wrapped rankings", function()
  it("reads old records without inventing time or repeat discoveries", function()
    local data = {
      ["2026-01"] = {
        a = {
          plays = 2,
          songs = {
            ["claire redfield|anniversary"] = {
              label = "Claire Redfield · Anniversary",
              plays = 2,
            },
          },
        },
      },
    }
    recap.add(data, "2026-12", "b", "plays", claire)
    recap.add(data, "2026-12", "b", "plays", inde)
    local totals = recap.summary(data, "2026-12")
    assert.equal(1, totals.discoveries)
    assert.equal(2, recap.summary(data, "2026-12", "b").discoveries)
    assert.equal(2, recap.summary(data, "2026").artists)
    assert.equal(0, totals.ms)
  end)
  it("credits a victory to the song playing at the time", function()
    local data = {}
    recap.add(data, "2026-12", "a", "plays", claire)
    recap.add(data, "2026-12", "a", "passed", inde)
    recap.add(data, "2026-12", "a", "passed", nil)
    local totals, songs = recap.summary(data, "2026")
    assert.equal(2, totals.passed)
    assert.equal(1, totals.discoveries)
    assert.equal("Claire Redfield · Anniversary", songs[1].label)
    stats.rank(songs, "passed")
    assert.equal("Inde Navarrete · Moonlight", songs[1].label)
    local card = table.concat(report.card("2026", totals, songs), "\n")
    assert.is_truthy(card:find("Inde Navarrete · Moonlight  ·  1", 1, true))
    assert.is_truthy(card:find("Listening  n/a", 1, true))
  end)
  it("fits a narrow terminal and keeps a valid row for an empty period", function()
    local totals, songs = recap.summary({}, "2026")
    local lines, first = report.lines(totals, songs, "plays", 36)
    assert.is_truthy(lines[first]:find("No music"))
    for _, line in ipairs(lines) do
      assert.is_true(vim.fn.strdisplaywidth(line) < 36)
    end
  end)
end)

describe("Wrapped panel", function()
  local original, register, columns
  before_each(function()
    original, register, columns =
      vim.api.nvim_get_current_win(), vim.fn.getreginfo('"'), vim.o.columns
  end)
  after_each(function()
    if vim.api.nvim_get_current_win() ~= original then
      vim.api.nvim_win_close(0, true)
    end
    vim.fn.setreg('"', register)
    vim.o.columns = columns
  end)
  it("keeps the selected song and the shared card consistent after sorting and resizing", function()
    local data = {}
    recap.add(data, "2026-12", "a", "plays", claire)
    recap.add(data, "2026-12", "a", "passed", inde)
    local totals, songs = recap.summary(data, "2026")
    local function press(key)
      vim.fn.maparg(key, "n", false, true).callback()
    end
    vim.o.columns = 110
    report.open("2026", "private-project", totals, songs)
    press("s")
    press("s")
    vim.o.columns = 46
    vim.api.nvim_exec_autocmds("VimResized", {})
    press("<CR>")
    assert.equal("Inde Navarrete · Moonlight", vim.fn.getreg('"'))
    press("y")
    assert.equal(2, #vim.fn.getreg('"', 1, true))
    press("c")
    assert.is_nil(vim.fn.getreg('"'):find("private-project", 1, true))
    assert.is_truthy(vim.fn.getreg('"'):find("Most played   Claire Redfield", 1, true))
    press("q")
    assert.equal(original, vim.api.nvim_get_current_win())
  end)
end)
