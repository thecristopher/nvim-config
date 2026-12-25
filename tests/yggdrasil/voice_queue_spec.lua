-- yggdrasil.voice's queue with the studio, the title and the dialogue box stubbed out, so what is said
-- and when can be followed without a sound player
local STUBBED = {
  "yggdrasil.voice",
  "yggdrasil.voice.studio",
  "yggdrasil.voice.dialogue",
  "yggdrasil.title",
  "yggdrasil.themes",
  "yggdrasil.git",
}

local saved = {}
local performed
local heard
local title

local function stub()
  for _, name in ipairs(STUBBED) do
    saved[name] = package.loaded[name]
    package.loaded[name] = nil
  end
  performed = {}
  heard = true
  title = { playing = false }
  package.loaded["yggdrasil.themes"] = {
    current = function()
      return { name = "raccoon", character = "Claire Redfield" }
    end,
  }
  package.loaded["yggdrasil.git"] = {
    repo = function()
      return nil
    end,
  }
  package.loaded["yggdrasil.title"] = {
    music_playing = function()
      return title.playing
    end,
  }
  package.loaded["yggdrasil.voice.dialogue"] = {
    setup = function() end,
    speak = function()
      return function() end
    end,
    write = function() end,
  }
  package.loaded["yggdrasil.voice.studio"] = {
    setup = function() end,
    perform = function(_, moment, _, on_done, on_start, current, _, directed, aloud)
      table.insert(performed, {
        moment = moment,
        on_done = on_done,
        current = current,
        directed = directed,
        aloud = aloud,
      })
      on_start(heard)
      return "Claire tells Inde about " .. moment
    end,
  }
  local voice = require("yggdrasil.voice")
  voice.setup()
  return voice
end

local function restore()
  for _, name in ipairs(STUBBED) do
    package.loaded[name] = saved[name]
  end
end

local function moments()
  return vim.tbl_map(function(entry)
    return entry.moment
  end, performed)
end

describe("voice queue", function()
  local voice

  before_each(function()
    voice = stub()
  end)

  after_each(restore)

  it("changes expression after the voice finishes without counting a second victory", function()
    local region = { name = "limbo", character = "Magik" }
    package.loaded["yggdrasil.themes"].current = function()
      return region
    end
    local seen, faces = 0, {}
    voice.witness = function()
      seen = seen + 1
    end
    package.loaded["yggdrasil.voice.dialogue"].speak = function(_, _, face, lead)
      table.insert(faces, { face, lead })
      return function() end
    end
    local pair = require("yggdrasil.franchise.lore.elizabeth.banter").Magik[2]
    voice.say("pushed", nil, require("yggdrasil.voice.banter").options("pushed", region, pair))
    assert.same({ { "daydreaming" } }, faces)
    performed[1].on_done()
    vim.wait(500, function()
      return #faces == 2
    end)
    assert.same({ { "daydreaming" }, { "teasing", "ahem" } }, faces)
    assert.equal(1, seen)
  end)

  it("drops the correction when the speaker changes", function()
    local region = { name = "limbo", character = "Magik" }
    package.loaded["yggdrasil.themes"].current = function()
      return region
    end
    voice.witness = function() end
    local pair = require("yggdrasil.franchise.lore.elizabeth.banter").Magik[1]
    voice.say("pushed", nil, require("yggdrasil.voice.banter").options("pushed", region, pair))
    region = { name = "limgrave", character = "Aelith" }
    performed[1].on_done()
    vim.wait(100)
    assert.equal(1, #performed)
  end)

  it("lets Claire finish the title's line before she greets Inde in the new region", function()
    title.playing = true
    voice.say("title_shown", nil, { quiet = true })
    voice.say("region_arrived")
    title.playing = false
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTitleMusicOver", modeline = false })
    vim.wait(1000, function()
      return #performed > 0
    end)
    vim.wait(100)
    assert.are.same({ "title_shown" }, moments())

    performed[1].on_done()
    vim.wait(1000, function()
      return #performed > 1
    end)
    assert.are.same({ "title_shown", "region_arrived" }, moments())
  end)

  it("keeps Claire quiet until the travel to Inde's project opens the screen", function()
    local signpost = require("yggdrasil.signpost")
    local traveling = signpost.traveling
    rawset(signpost, "traveling", function()
      return true
    end)
    voice.say("traveled")
    assert.are.same({}, moments())
    signpost.traveling = traveling
    vim.api.nvim_exec_autocmds("User", { pattern = "YggdrasilTravelOver", modeline = false })
    vim.wait(1000, function()
      return #performed > 0
    end)
    assert.are.same({ "traveled" }, moments())
  end)

  it("lets Malenia finish the commit before she tells Inde the trial failed", function()
    voice.say("committing")
    voice.say("trial_failed")
    assert.are.same({ "committing" }, moments())
    assert.is_true(performed[1].current())

    performed[1].on_done()
    vim.wait(1000, function()
      return #performed > 1
    end)
    assert.are.same({ "committing", "trial_failed" }, moments())
  end)

  it("never lets two louder moments cut Claire's welcome back to Inde", function()
    voice.say("woke")
    voice.say("ci_passed")
    voice.say("boss_appeared")
    assert.are.same({ "woke" }, moments())

    performed[1].on_done()
    vim.wait(1000, function()
      return #performed > 1
    end)
    vim.wait(100)
    assert.are.same({ "woke", "boss_appeared" }, moments())
  end)

  it("has Malenia say her reply to Claire word for word, then the scene it opened", function()
    voice.say("answered", nil, { line = "One song, Claire.", next = { moment = "turned" } })
    assert.equal("One song, Claire.", performed[1].directed)
    performed[1].on_done()
    vim.wait(1000, function()
      return #performed > 1
    end)
    assert.are.same({ "answered", "turned" }, moments())
  end)

  it("lets Malenia answer Margit out loud after the PR opened the browser", function()
    voice.say("boss_fell", nil, { as = "Margit", next = { moment = "shipped_fix" } })
    assert.is_nil(performed[1].aloud)
    performed[1].on_done()
    vim.wait(1000, function()
      return #performed > 1
    end)
    assert.equal("shipped_fix", performed[2].moment)
    assert.is_true(performed[2].aloud)
  end)

  it("keeps Malenia's place after Margit when Claire's news comes meanwhile", function()
    voice.say("boss_fell", nil, { as = "Margit", next = { moment = "shipped_fix" } })
    voice.say("ci_passed")
    for count = 1, 2 do
      performed[count].on_done()
      vim.wait(1000, function()
        return #performed > count
      end)
    end
    assert.are.same({ "boss_fell", "shipped_fix", "ci_passed" }, moments())
  end)

  it("lets Inde read words whose voice never came before the next line", function()
    heard = false
    voice.say("boss_fell", nil, { next = { moment = "shipped_fix" } })
    performed[1].on_done()
    vim.wait(300)
    assert.are.same({ "boss_fell" }, moments())
    vim.wait(6000, function()
      return #performed > 1
    end)
    assert.are.same({ "boss_fell", "shipped_fix" }, moments())
  end)

  it("tells once when Malenia's line is over, never while she speaks", function()
    local over = {}
    voice.say("doubting", nil, {
      on_over = function(line)
        over[#over + 1] = line
      end,
    })
    vim.wait(100)
    assert.are.same({}, over)
    performed[1].on_done()
    vim.wait(8000, function()
      return #over > 0
    end)
    assert.are.same({ "Claire tells Inde about doubting" }, over)
  end)
end)
