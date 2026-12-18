local validate = require("yggdrasil.franchise.actions.validate")

local function lore()
  return vim.deepcopy(require("yggdrasil.franchise.actions").lore("resident_evil"))
end

local function mentions(problems, text)
  for _, problem in ipairs(problems) do
    if problem:find(text, 1, true) then
      return true
    end
  end
  return false
end

describe("problems", function()
  it("finds nothing wrong with Resident Evil", function()
    assert.same({}, validate.problems(lore()))
  end)

  it("notices a hub key the safe room forgot to name", function()
    local broken = lore()
    broken.hud.keys.f.slot = nil
    assert.is_true(mentions(validate.problems(broken), "hud.keys.f.slot"))
  end)

  it("notices the safe room without a word for its condition", function()
    local broken = lore()
    broken.hud.stats.danger = nil
    assert.is_true(mentions(validate.problems(broken), "hud.stats.danger"))
  end)

  it("notices a region without a boss", function()
    local broken = lore()
    broken.bosses.raccoon_city = nil
    assert.is_true(mentions(validate.problems(broken), "raccoon_city has no boss"))
  end)

  it("notices Claire with nothing to say when a push lands", function()
    local broken = lore()
    broken.voices.raccoon_city.pushed = nil
    assert.is_true(mentions(validate.problems(broken), "raccoon_city has no voice for pushed"))
  end)

  it("notices Claire's radio with no glyph for her backup", function()
    local broken = lore()
    broken.claude.glyphs.crew = nil
    assert.is_true(mentions(validate.problems(broken), "claude.glyphs.crew"))
  end)

  it("notices a plan mode sigil missing from the crown", function()
    local broken = lore()
    broken.claude.glyphs.modes.plan = nil
    assert.is_true(mentions(validate.problems(broken), "claude.glyphs.modes.plan"))
  end)

  it("refuses a summon nobody built", function()
    local broken = lore()
    broken.mechanics.summon = "carrier_pigeon"
    assert.is_true(mentions(validate.problems(broken), "mechanics.summon is carrier_pigeon"))
  end)

  it("notices a franchise that never says what Claude is doing", function()
    local broken = lore()
    broken.lines["summon.thinking"] = nil
    assert.is_true(mentions(validate.problems(broken), 'lines["summon.thinking"]'))
  end)

  it("refuses a lock on nobody built for Leon", function()
    local broken = lore()
    broken.skin.combat.lockon = "harpoon"
    assert.is_true(mentions(validate.problems(broken), "skin.combat.lockon is harpoon"))
  end)

  it("notices a reticle missing a corner", function()
    local broken = lore()
    broken.skin.combat.reticle = { "┏", "┓", "┛" }
    assert.is_true(mentions(validate.problems(broken), "reticle needs four corners"))
  end)

  it("notices a franchise with no name for the drills", function()
    local broken = lore()
    broken.coach.training = nil
    assert.is_true(mentions(validate.problems(broken), "coach.training"))
  end)

  it("notices a franchise with no words for the CI run", function()
    local broken = lore()
    broken.ci.failed = nil
    assert.is_true(mentions(validate.problems(broken), "ci.failed"))
  end)

  it("notices a bestiary with no enemies for Leon to fight", function()
    local broken = lore()
    broken.bestiary.enemies = {}
    assert.is_true(mentions(validate.problems(broken), "bestiary.enemies is empty"))
  end)

  it("notices a coach that cannot sell Claire a hint", function()
    local broken = lore()
    broken.coach.hint = nil
    assert.is_true(mentions(validate.problems(broken), "coach.hint"))
  end)

  it("notices a missing word", function()
    local broken = lore()
    broken.words.traveler = nil
    assert.is_true(mentions(validate.problems(broken), "words.traveler"))
  end)

  it("asks for typewriter words only when the franchise rests at one", function()
    local elden = vim.deepcopy(require("yggdrasil.franchise.actions").lore("elden_ring"))
    assert.is_false(mentions(validate.problems(elden), "words.typewriter"))
    local broken = lore()
    broken.words.typewriter = nil
    assert.is_true(mentions(validate.problems(broken), "words.typewriter"))
  end)

  it("notices the music panel missing the words Claire sings to Inde", function()
    local broken = lore()
    broken.music.missing = nil
    assert.is_true(mentions(validate.problems(broken), "music.missing"))
  end)

  it("notices the music panel missing its progress bar", function()
    local broken = lore()
    broken.skin.music.bar = nil
    assert.is_true(mentions(validate.problems(broken), "skin.music.bar"))
  end)

  it("notices a skin with no spinner for Claire's loading screen", function()
    local broken = lore()
    broken.skin.glyphs.spinner = nil
    assert.is_true(mentions(validate.problems(broken), "skin.glyphs.spinner"))
  end)

  it("notices a skin with no glyph for Jill's warnings", function()
    local broken = lore()
    broken.skin.icons.warn = nil
    assert.is_true(mentions(validate.problems(broken), "skin.icons.warn"))
  end)

  it("notices a palette slot that is not a color", function()
    local broken = lore()
    broken.regions[1].palette.text = "white"
    assert.is_true(mentions(validate.problems(broken), "palette.text"))
  end)

  it("notices Claire and Jill sharing an accent", function()
    local broken = lore()
    broken.regions[2].palette.yellow = broken.regions[1].palette.yellow
    assert.is_true(mentions(validate.problems(broken), "shares its accent"))
  end)

  it("notices a portrait that is not on disk", function()
    local function nothing_on_disk()
      return false
    end
    assert.is_true(
      mentions(validate.problems(lore(), nothing_on_disk), "is not in images/portraits")
    )
  end)

  it("notices Claire traveling by a mechanic nobody built", function()
    local broken = lore()
    broken.mechanics.travel = "helicopter"
    assert.is_true(mentions(validate.problems(broken), "mechanics.travel is helicopter"))
  end)

  it("accepts every travel, status and rest Elizabeth plays", function()
    local dressed = lore()
    dressed.mechanics.travel = "curtain"
    dressed.mechanics.status = "heartbeat"
    dressed.mechanics.rest = "golden_hour"
    dressed.words.intermission = "Intermission"
    dressed.words.back_soon = "Back in five"
    assert.same({}, validate.problems(dressed))
  end)

  it("accepts the photo studio's shutter and light meter", function()
    local dressed = lore()
    dressed.mechanics.travel = "shutter"
    dressed.mechanics.status = "lightmeter"
    assert.same({}, validate.problems(dressed))
  end)

  it("accepts Inde's whole signature under every role", function()
    local signed = lore()
    signed.skin.signature =
      { name = "Inde Navarrete", color = "#E0457B", monogram = "I", kiss = "x" }
    assert.same({}, validate.problems(signed))
  end)

  it("notices a signature without its kiss", function()
    local broken = lore()
    broken.skin.signature = { name = "Inde Navarrete", color = "#E0457B", monogram = "I" }
    assert.is_true(mentions(validate.problems(broken), "skin.signature.kiss is missing"))
  end)

  it("notices a signature color that is not a hex color", function()
    local broken = lore()
    broken.skin.signature = { name = "Claire", color = "lipstick", monogram = "C", kiss = "x" }
    assert.is_true(mentions(validate.problems(broken), "skin.signature.color must be #RRGGBB"))
  end)

  it("asks a golden hour rest for its intermission card", function()
    local broken = lore()
    broken.mechanics.rest = "golden_hour"
    assert.is_true(mentions(validate.problems(broken), "words.intermission is missing"))
  end)

  it("notices a banner look nobody draws", function()
    local broken = lore()
    broken.banner_styles = { died = { look = "confetti" } }
    assert.is_true(mentions(validate.problems(broken), "banner_styles.died.look is confetti"))
  end)

  it("notices a HUD view that does not exist", function()
    local broken = lore()
    broken.skin.dashboard = "love_letters"
    assert.is_true(mentions(validate.problems(broken), "skin.dashboard is love_letters"))
  end)

  it("notices a title style the title screen cannot draw", function()
    local broken = lore()
    broken.skin.title.style = "confetti"
    assert.is_true(mentions(validate.problems(broken), "skin.title.style is confetti"))
  end)

  it("notices a figure that is not on disk", function()
    local broken = lore()
    broken.regions[1].figure = "claire_whole.jpg"
    local function only_portraits(file)
      return file ~= "claire_whole.jpg"
    end
    assert.is_true(mentions(validate.problems(broken, only_portraits), "figure claire_whole.jpg"))
  end)

  it("accepts a villain who steals the scene", function()
    local dressed = lore()
    dressed.mechanics.boss = "scene"
    assert.same({}, validate.problems(dressed))
  end)

  it("notices a border nvim-ufo would refuse while Claire travels", function()
    local broken = lore()
    broken.skin.border = "bold"
    assert.is_true(mentions(validate.problems(broken), "skin.border is bold"))
  end)

  it("notices a line Claire never says in her own words", function()
    local broken = lore()
    broken.lines["commit.drafting"] = nil
    assert.is_true(mentions(validate.problems(broken), 'lines["commit.drafting"] is missing'))
  end)

  it("notices an arc that waits for a moment no voice ever says", function()
    local broken = lore()
    broken.script = vim.deepcopy(broken.script or {})
    broken.script.raccoon_city = {
      arc = { doubt_at = 10, turn_at = 20, devoted_at = 40, turn_needs = { "boss_feled" } },
    }
    assert.is_true(mentions(validate.problems(broken), "raccoon_city arc counts boss_feled"))
  end)

  it("accepts an arc that values Claire's green tests and Nemesis falling", function()
    local fine = lore()
    fine.script = vim.deepcopy(fine.script or {})
    fine.script.raccoon_city = {
      arc = {
        doubt_at = 10,
        turn_at = 20,
        devoted_at = 40,
        deltas = { trial_passed = 3 },
        turn_needs = { "boss_fell" },
      },
    }
    assert.is_false(mentions(validate.problems(fine), "arc counts"))
  end)

  it("notices a missing skin piece", function()
    local broken = lore()
    broken.skin = vim.deepcopy(broken.skin)
    broken.skin.border = nil
    assert.is_true(mentions(validate.problems(broken), "skin.border"))
  end)
end)
