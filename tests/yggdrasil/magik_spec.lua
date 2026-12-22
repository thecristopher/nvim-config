local approval = require("yggdrasil.approval.actions")
local bonds = require("yggdrasil.approval.bonds")
local director = require("yggdrasil.voice.director")
local lore = require("yggdrasil.franchise.actions").lore("elizabeth")
local arc = lore.script.limbo.arc
local role = { key = "elizabeth/limbo", arc = arc }
local week = "2026-12-07"
describe("Magik in Limbo", function()
  it("waits for a repair or victory and keeps the key across Monday", function()
    for _, moment in ipairs({ "shipped_fix", "conflicts_cleared", "boss_felled", "boss_fell" }) do
      local saved = { week = week, role = role.key, points = 90, doubted = true }
      assert.is_false(approval.ready_to_turn(saved, arc))
      local root, scene = bonds.update(saved, week, role, function(state)
        return approval.witness(state, moment, arc, week)
      end)
      assert.equal("turned", scene)
      local next_week, bond = bonds.read(root, "2026-12-14", role)
      assert.equal("turned", next_week.last)
      assert.equal(week, bond.first.turned)
      assert.equal(2, #bond.unlocked)
      assert.equal(
        0,
        bonds.read(root, week, { key = "elizabeth/limgrave", arc = lore.script.limgrave.arc }).points
      )
    end
  end)
  it("pairs all expressions with local files", function()
    for _, face in ipairs(require("yggdrasil.voice.avatar").faces) do
      assert.equal(1, vim.fn.filereadable("images/companions/magik/" .. face .. ".png"))
    end
  end)
  it("recognizes who came from Limbo even after a queued greeting", function()
    for _, hero in ipairs({ "Shadowheart", "Aelith" }) do
      local data = {}
      director.advance(data, hero, "morning", { time = 1 })
      director.advance(data, "Magik", "song_noticed", { time = 2, song = "a" })
      local ctx = { time = 90000, song = "a", tier = 2 }
      local scenes = require("yggdrasil.voice.continuity")
      assert.equal(
        scenes.line(hero, "shared_song"),
        director.advance(data, hero, "song_noticed", ctx)
      )
      assert.equal(
        require("yggdrasil.franchise.lore.elizabeth.companion")[hero].handoff2_limbo,
        director.advance(data, hero, "morning", ctx)
      )
    end
  end)
  it("says more between the lines the more she trusts, and nothing while guarded", function()
    local function said(stage, moment)
      return #approval.staged(lore.script.limbo, stage).takes[moment]
    end
    assert.equal(said("guarded", "hint") + 1, said("thawing", "hint"))
    assert.equal(said("guarded", "pushed"), said("thawing", "pushed"))
    assert.equal(said("guarded", "pushed") + 1, said("turned", "pushed"))
    assert.equal(said("guarded", "pushed") + 1, said("devoted", "pushed"))
  end)
  it("writes the same bold line she speaks, without its tags", function()
    local written = approval.staged(lore.voices.limbo, "devoted").pr_opened
    assert.equal("Let them read every line. I already know how you end.", written[#written])
  end)
  it("renders each stage with a distinct morning in voice and text", function()
    local seen = {}
    for _, stage in ipairs(approval.STAGES) do
      local take = approval.staged(lore.script.limbo, stage).takes.morning[1]
      local text = approval.staged(lore.voices.limbo, stage).morning[1]
      assert.is_nil(seen[text])
      seen[text] = true
      assert.equal(require("yggdrasil.voice.studio.actions").plain(take), text)
    end
  end)
end)
