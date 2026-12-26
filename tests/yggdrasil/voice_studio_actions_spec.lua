local actions = require("yggdrasil.voice.studio.actions")
local budget = require("yggdrasil.voice.studio.actions.budget")
local fish = require("yggdrasil.voice.studio.actions.fish")
local writer = require("yggdrasil.voice.studio.actions.writer")

local date_night = "[warm] Dinner's on me tonight, <emphasis>Inde.</emphasis> [break] I'm driving."

describe("plain", function()
  it("shows Claire's words without her direction or tags", function()
    assert.equal("Dinner's on me tonight, Inde. I'm driving.", actions.plain(date_night))
  end)

  it("leaves a line without markup alone", function()
    assert.equal("Malenia keeps her promise.", actions.plain("Malenia keeps her promise."))
  end)
end)

describe("for_model", function()
  it("keeps Claire's take whole for Drama 3", function()
    assert.equal(date_night, actions.for_model(date_night, "drama-3"))
  end)

  it("turns paired tags into cues before the words for the free model", function()
    assert.equal(
      "[warm] Dinner's on me tonight, [emphasis] Inde. [break] I'm driving.",
      actions.for_model(date_night, "s2.1-pro-free")
    )
  end)

  it("whispers Malenia's vow on the free model too", function()
    assert.equal(
      "Rest. [whispering] Only for you.",
      actions.for_model("Rest. <whisper>Only for you.</whisper>", "s2.1-pro-free")
    )
  end)
end)

local mai_date = "[flirty] 今夜はデートよ、イン。 || Tonight is our date, Inde."

describe("subtitles", function()
  it("says Mai's date out loud in Japanese", function()
    assert.equal("[flirty] 今夜はデートよ、イン。", actions.spoken(mai_date))
  end)

  it("shows Inde the English subtitle of Mai's date", function()
    assert.equal("Tonight is our date, Inde.", actions.plain(mai_date))
  end)

  it("sends Fish Audio only the Japanese words", function()
    assert.equal(
      "[flirty] 今夜はデートよ、イン。",
      actions.for_model(mai_date, "drama-3")
    )
  end)

  it("leaves a take read in its own language whole", function()
    assert.equal(date_night, actions.spoken(date_night))
    assert.is_nil(actions.subtitle(date_night))
  end)
end)

describe("speakable_branch", function()
  it("drops the prefix and the ticket key from Inde's branch", function()
    assert.equal(
      "anniversary playlist",
      actions.speakable_branch("feature/SPLT-42-anniversary-playlist")
    )
  end)

  it("reads a plain branch as words", function()
    assert.equal("love notes", actions.speakable_branch("love_notes"))
  end)
end)

describe("pool", function()
  it("joins Claire's script takes and fresh ones, filling the branch", function()
    local lines = actions.pool({ "Pushed {branch}." }, { "Ride's not over." }, { branch = "dates" })
    assert.same({ "Pushed dates.", "Ride's not over." }, lines)
  end)

  it("leaves out a take whose hole Malenia has no value for", function()
    assert.same({ "It is sent." }, actions.pool({ "{boss} falls.", "It is sent." }, nil, nil))
  end)

  it("never lists the same take twice", function()
    assert.same({ "All green." }, actions.pool({ "All green." }, { "All green." }, nil))
  end)

  it("marks the takes that name Inde's push as only worth saying now", function()
    local _, eventful = actions.pool(
      { "Pushed {branch}.", "Happy {weekday}, Inde." },
      nil,
      { branch = "love notes", weekday = "Friday" },
      "pushed"
    )
    assert.is_true(eventful["Pushed love notes."])
    assert.is_nil(eventful["Happy Friday, Inde."])
  end)

  it("remembers the take each of Claire's lines came from", function()
    local _, _, origin = actions.pool({ "Pushed {branch}." }, nil, { branch = "dates" }, "pushed")
    assert.equal("Pushed {branch}.", origin["Pushed dates."])
  end)
end)

describe("written", function()
  it("turns Malenia's takes into words to read when she cannot be heard", function()
    assert.same(
      { "Rise. Again.", "Kneel, Inde." },
      actions.written({ "[firm] Rise. [break] Again." }, { "<soft>Kneel, Inde.</soft>" }, nil)
    )
  end)
end)

describe("bond", function()
  it("tells the writer where Shadowheart stands with Cris this week", function()
    local bond = actions.bond("Elizabeth plays {character}.", "She turned from Shar.")
    assert.equal(
      "Elizabeth plays {character}.\nWhere she stands with him this week: She turned from Shar.",
      bond
    )
  end)

  it("keeps Malenia's bond as it is when she has no arc", function()
    assert.equal("Elizabeth plays Malenia.", actions.bond("Elizabeth plays Malenia.", nil))
  end)
end)

describe("without", function()
  it("leaves out the takes Inde banned from Claire's role", function()
    local kept = actions.without({ morning = { "Coffee?", "Rise and shine." } }, { "Coffee?" })
    assert.same({ "Rise and shine." }, kept.morning)
  end)
end)

describe("holes", function()
  it("lets Leon name the branch at a push and the day anywhere", function()
    assert.same({ "branch", "weekday", "daypart", "repo" }, actions.holes("pushed"))
    assert.same({ "weekday", "daypart", "repo" }, actions.holes("morning"))
  end)
end)

describe("on_time", function()
  it("plays Claire's take while the moment still matters, and not after", function()
    assert.is_true(actions.on_time(actions.LATE_MS))
    assert.is_false(actions.on_time(actions.LATE_MS + 1))
  end)

  it("keeps Claire's take quiet when Leon cut in while it was on its way", function()
    assert.is_false(actions.on_time(0, true))
  end)
end)

describe("cache_name", function()
  it("caches Claire's take apart per model", function()
    local paid = actions.cache_name("drama-3", date_night)
    local free = actions.cache_name("s2.1-pro-free", date_night)
    assert.truthy(paid:match("^drama%-3%-%x+%-%d+%.mp3$"))
    assert.are_not.equal(paid, free)
  end)
end)

describe("choose", function()
  local lines = { "Heard before.", "Never heard." }
  local cached = { ["Heard before."] = "/voices/claire/heard.mp3" }

  it("plays a cached take at once and voices the unheard one behind it", function()
    local take, voice_first, prefetch =
      actions.choose(lines, cached, { roll = 0, fresh_roll = 0, can_voice = true })
    assert.equal("Heard before.", take)
    assert.is_false(voice_first)
    assert.equal("Never heard.", prefetch)
  end)

  it("waits on the network for a take that names Inde's push right now", function()
    local take, voice_first, prefetch = actions.choose(lines, cached, {
      roll = 0,
      fresh_roll = 0,
      can_voice = true,
      eventful = { ["Never heard."] = true },
    })
    assert.equal("Never heard.", take)
    assert.is_true(voice_first)
    assert.is_nil(prefetch)
  end)

  it("never prefetches while the studio is local", function()
    local _, _, prefetch =
      actions.choose(lines, cached, { roll = 0, fresh_roll = 0, can_voice = false })
    assert.is_nil(prefetch)
  end)

  it("plays a cached take the rest of the time", function()
    local take, voice_first =
      actions.choose(lines, cached, { roll = 0, fresh_roll = 0.9, can_voice = true })
    assert.equal("Heard before.", take)
    assert.is_false(voice_first)
  end)

  it("only plays what is cached when the studio is local", function()
    local take, voice_first =
      actions.choose(lines, cached, { roll = 0, fresh_roll = 0, can_voice = false })
    assert.equal("Heard before.", take)
    assert.is_false(voice_first)
  end)

  it("voices a take when Malenia has nothing cached at all", function()
    local _, voice_first = actions.choose(
      lines,
      {},
      { roll = 0, fresh_roll = 0.9, can_voice = true }
    )
    assert.is_true(voice_first)
  end)

  it("stays quiet with nothing cached and no way to voice", function()
    assert.is_nil((actions.choose(lines, {}, { roll = 0, fresh_roll = 0, can_voice = false })))
  end)
end)

describe("next_to_bake", function()
  local takes = { morning = { "Morning, Inde.", "Coffee first." }, pushed = { "Pushed {branch}." } }

  it("bakes Claire's script in order, skipping what already has paid audio", function()
    local take = actions.next_to_bake({ "morning", "pushed" }, takes, {}, function(text)
      return text == "Morning, Inde."
    end)
    assert.equal("Coffee first.", take)
  end)

  it("leaves takes with holes for the moment they happen", function()
    local take = actions.next_to_bake({ "pushed" }, takes, {}, function()
      return false
    end)
    assert.is_nil(take)
  end)

  it("bakes fresh takes once the script is done", function()
    local take = actions.next_to_bake(
      { "morning" },
      takes,
      { morning = { "A love note." } },
      function(text)
        return text ~= "A love note."
      end
    )
    assert.equal("A love note.", take)
  end)
end)

describe("clip_name", function()
  it("names Claire's clip after the moment and what she says", function()
    assert.truthy(
      actions.clip_name("morning", "Morning, Inde."):match("^morning%-%x%x%x%x%x%x%x%x$")
    )
  end)

  it("gives Claire's take a new clip name once its words change", function()
    assert.are_not.equal(
      actions.clip_name("morning", "Morning, Inde."),
      actions.clip_name("morning", "Morning, Inde. Coffee's on.")
    )
  end)

  it("keeps Mai's clip when only her subtitle changes", function()
    assert.equal(
      actions.clip_name("morning", "[bright] おはよう、イン！ || Morning, Inde!"),
      actions.clip_name("morning", "[bright] おはよう、イン！ || Good morning, Inde!")
    )
  end)
end)

describe("recorded", function()
  local takes = { morning = { "Morning, Inde.", "Coffee first." }, woke = { "You're back." } }
  local extensions = { mp3 = true }
  local first = actions.clip_name("morning", "Morning, Inde.")

  it("finds the take Claire recorded by hand for those exact words", function()
    local found = actions.recorded(takes, { first .. ".mp3", "notes.txt" }, extensions)
    assert.equal(first .. ".mp3", found["Morning, Inde."])
    assert.is_nil(found["Coffee first."])
  end)

  it("never plays an old clip under a take whose words changed", function()
    local found = actions.recorded(takes, { "morning.mp3", "morning_2.mp3" }, extensions)
    assert.is_nil(found["Morning, Inde."])
    assert.is_nil(found["Coffee first."])
  end)
end)

describe("prune_plan", function()
  local month = 30 * 86400
  local live = { ["drama-3-aaa-10.mp3"] = true, ["s2.1-pro-free-aaa-10.mp3"] = true }

  it("deletes Malenia's free take once her paid one exists", function()
    local files = {
      { name = "drama-3-aaa-10.mp3", age_s = 10 },
      { name = "s2.1-pro-free-aaa-10.mp3", age_s = 10 },
    }
    assert.same({ "s2.1-pro-free-aaa-10.mp3" }, actions.prune_plan(files, live, month))
  end)

  it("keeps a branch's take nobody can name until it is a month old", function()
    local files = { { name = "drama-3-bbb-20.mp3", age_s = 3600 } }
    assert.same({}, actions.prune_plan(files, live, month))
  end)

  it("deletes a take nobody says once it is older than a month", function()
    local files = { { name = "drama-3-bbb-20.mp3", age_s = month + 1 } }
    assert.same({ "drama-3-bbb-20.mp3" }, actions.prune_plan(files, live, month))
  end)

  it("keeps an old take Claire still says", function()
    local files = { { name = "drama-3-aaa-10.mp3", age_s = month * 3 } }
    assert.same({}, actions.prune_plan(files, live, month))
  end)
end)

describe("coverage", function()
  it("counts how much of Malenia's role is voiced", function()
    local voiced, total = actions.coverage(
      { solved = { "A clean strike.", "Rise." }, boss_felled = { "{boss} falls." } },
      { solved = { "Kneel." } },
      function(text)
        return text == "Rise."
      end
    )
    assert.equal(1, voiced)
    assert.equal(3, total)
  end)
end)

describe("budget", function()
  local limits = budget.limits()
  local today = budget.rollover(nil, "2026-11-27")

  it("starts a new studio in cache-only mode", function()
    assert.equal(0, today.spent)
    assert.equal("local", today.mode)
  end)

  it("starts the spend over on a new day but keeps the balance", function()
    local next_day = budget.rollover({ day = "2026-11-26", spent = 0.4, balance = 4 }, "2026-11-27")
    assert.equal(0, next_day.spent)
    assert.equal(4, next_day.balance)
  end)

  it("lets Drama 3 voice Claire's take while the day has room", function()
    assert.equal(budget.PAID, budget.model(today, 120, limits))
  end)

  it("falls back to the free model once the daily cap is reached", function()
    local spent = vim.tbl_extend("force", today, { spent = limits.daily })
    assert.equal(budget.FREE, budget.model(spent, 120, limits))
  end)

  it("falls back when the balance would dig below the floor", function()
    local low = vim.tbl_extend("force", today, { balance = limits.floor })
    assert.is_false((budget.paid_allowed(low, 120, limits)))
  end)

  it("falls back for the rest of the day once the account is out of credit", function()
    local broke = vim.tbl_extend("force", today, { broke = today.day })
    local allowed, reason = budget.paid_allowed(broke, 120, limits)
    assert.is_false(allowed)
    assert.equal("out of credit", reason)
  end)

  it("writes what Malenia's take cost into the day, the month and the balance", function()
    local after = budget.spend(vim.tbl_extend("force", today, { balance = 5 }), 1000)
    assert.equal(budget.cost(1000), after.spent)
    assert.equal(budget.cost(1000), after.month_spent)
    assert.equal(5 - budget.cost(1000), after.balance)
  end)

  it("asks Claude for fresh takes only a few times a day", function()
    assert.is_true(budget.writer_due(today, limits))
    assert.is_false(
      budget.writer_due(vim.tbl_extend("force", today, { writes = limits.writes }), limits)
    )
  end)

  it("takes the config's cap over the default", function()
    assert.equal(1, budget.limits({ daily = 1 }).daily)
  end)
end)

describe("fish", function()
  it("asks for Claire's take as a small mp3 in her voice", function()
    local body = vim.json.decode(fish.body("Hi, Inde.", "claire-voice"))
    assert.equal("Hi, Inde.", body.text)
    assert.equal("claire-voice", body.reference_id)
    assert.equal(fish.BITRATE, body.mp3_bitrate)
  end)

  it("sends the model as a header and the body on stdin", function()
    local command = fish.tts_command("key", "drama-3", "/tmp/take.mp3", '{"text":"Hi"}')
    assert.truthy(command.stdin:find('header = "model: drama-3"', 1, true))
    assert.truthy(command.stdin:find('data-binary = "{\\"text\\":\\"Hi\\"}"', 1, true))
  end)

  it("keeps Claire's key out of the process list", function()
    for _, command in ipairs({
      fish.tts_command("claires-key", "drama-3", "/tmp/take.mp3", "{}"),
      fish.wallet_command("claires-key"),
    }) do
      assert.is_nil(table.concat(command, " "):find("claires-key", 1, true))
      assert.truthy(command.stdin:find("Bearer claires-key", 1, true))
    end
  end)

  it("reads a real take as ok, a 402 as broke and the rest as failed", function()
    assert.equal("ok", fish.outcome(0, "200", 30000))
    assert.equal("broke", fish.outcome(0, "402", 40))
    assert.equal("failed", fish.outcome(0, "200", 40))
    assert.equal("failed", fish.outcome(6, "000", 0))
  end)

  it("reads the balance of Inde's wallet", function()
    assert.equal(5.99147, fish.balance('{"credit":"5.99147","cumulative_top_up":"5"}'))
    assert.is_nil(fish.balance("not json"))
  end)
end)

describe("writer", function()
  local sheet = "# Voices\n\n## Claire Redfield\n\nShort and direct.\n\n## Leon S. Kennedy\n\nDry."

  it("finds Claire's section of the voice sheet by her first name", function()
    assert.equal("## Claire Redfield\n\nShort and direct.\n", writer.sheet_section(sheet, "Claire"))
  end)

  it("finds no section for a character the sheet never wrote", function()
    assert.is_nil(writer.sheet_section(sheet, "Wesker"))
  end)

  it("writes next for the moments with the fewest fresh takes, in script order", function()
    local moments = writer.moments_to_write(
      { "morning", "pushed", "woke" },
      { morning = { "a", "b" }, woke = { "c" } },
      2
    )
    assert.same({ "pushed", "woke" }, moments)
  end)

  it("tells Claude who speaks, what happened and what was already said", function()
    local prompt = writer.prompt({
      character = "Malenia",
      world = "Elphael",
      sheet = "## Malenia\nSolemn.",
      moments = { "boss_felled" },
      takes = { boss_felled = { "Radahn falls." } },
      fresh = {},
    })
    assert.truthy(prompt:find("Malenia (Elphael)", 1, true))
    assert.truthy(prompt:find("he opened the PR of his branch and its boss fell", 1, true))
    assert.truthy(prompt:find("{boss}", 1, true))
    assert.truthy(prompt:find("Already said: Radahn falls.", 1, true))
  end)

  it("asks Claude for several candidates and names the shared holes", function()
    local prompt = writer.prompt({
      character = "Claire",
      world = "Raccoon City",
      moments = { "morning" },
      takes = {},
      fresh = {},
      banned = { "Rise and grind, Inde." },
    })
    assert.truthy(prompt:find("array of " .. writer.CANDIDATES, 1, true))
    assert.truthy(prompt:find("{weekday}", 1, true))
    assert.truthy(prompt:find("- Rise and grind, Inde.", 1, true))
  end)

  it("keeps the first of Malenia's candidates that passes the checks", function()
    local answer = '{"morning": ["[a] [b] Too many directions.", "[soft] Morning, Inde."]}'
    assert.same({ morning = "[soft] Morning, Inde." }, writer.parse(answer, { "morning" }))
  end)

  it("throws away a candidate that paraphrases a take Claire already has", function()
    local known = { morning = { "[warm] Coffee is ready, Inde." } }
    local answer = '{"morning": ["[soft] Inde, coffee is ready."]}'
    assert.same({}, writer.parse(answer, { "morning" }, known))
  end)

  it("keeps one take per moment asked from Claude's answer, even inside a code fence", function()
    local answer = '```json\n{"morning": "[warm] Morning, Inde.", "woke": "x", "pushed": ""}\n```'
    assert.same(
      { morning = "[warm] Morning, Inde." },
      writer.parse(answer, { "morning", "pushed" })
    )
  end)

  it("throws away a take with an em dash", function()
    assert.same({}, writer.parse('{"morning": "Morning — Inde."}', { "morning" }))
  end)

  it("finds nothing in an answer that is not JSON", function()
    assert.same({}, writer.parse("Sorry, I can't.", { "morning" }))
  end)

  it("keeps only the newest fresh takes per moment", function()
    local fresh = { morning = { "1", "2", "3", "4", "5", "6" } }
    local merged = writer.merge(fresh, { morning = "7" })
    assert.same({ "2", "3", "4", "5", "6", "7" }, merged.morning)
  end)

  it("lets a take nobody voiced go before one Inde paid for", function()
    local fresh = { morning = { "1", "2", "3", "4", "5", "6" } }
    local merged = writer.merge(fresh, { morning = "7" }, function(take)
      return take == "1"
    end)
    assert.same({ "1", "3", "4", "5", "6", "7" }, merged.morning)
  end)

  it("never lets an import bring back a take Inde banned", function()
    local joined = writer.join(
      {},
      { ["elden_ring/haligtree"] = { solved = { "Rise.", "Kneel." } } },
      { ["elden_ring/haligtree"] = { "Rise." } }
    )
    assert.same({ "Kneel." }, joined["elden_ring/haligtree"].solved)
  end)

  it("joins an imported library into Malenia's without repeating a take", function()
    local joined = writer.join(
      { ["elden_ring/haligtree"] = { solved = { "Rise." } } },
      { ["elden_ring/haligtree"] = { solved = { "Rise.", "Kneel." } } }
    )
    assert.same({ "Rise.", "Kneel." }, joined["elden_ring/haligtree"].solved)
  end)
end)

describe("writer in another language", function()
  local brief = {
    character = "Mai",
    world = "Shiranui Dojo",
    moments = { "pushed" },
    takes = {},
    fresh = {},
    language = "ja",
  }

  it("asks Mai's lines in Japanese with an English subtitle", function()
    local prompt = writer.prompt(brief)
    assert.truthy(prompt:find("speaks only Japanese", 1, true))
    assert.truthy(prompt:find(actions.SUBTITLE, 1, true))
  end)

  it("never asks Claire for a subtitle", function()
    brief.language = nil
    assert.is_nil(writer.prompt(brief):find("speaks only", 1, true))
  end)

  it("keeps only the candidate that carries Inde's subtitle", function()
    local answer = vim.json.encode({
      pushed = {
        "[whoosh] {branch}が飛んだ！",
        "[whoosh] {branch}が飛んだ！ || {branch} is flying!",
      },
    })
    local takes = writer.parse(answer, { "pushed" }, {}, true)
    assert.equal("[whoosh] {branch}が飛んだ！ || {branch} is flying!", takes.pushed)
  end)
end)

for _, franchise in ipairs({ "elden_ring", "resident_evil", "elizabeth" }) do
  describe(franchise .. " script", function()
    local lore = require("yggdrasil.franchise.actions").lore(franchise)
    local voice = require("yggdrasil.voice.actions")
    local moments = vim.list_extend(vim.deepcopy(voice.MOMENTS), voice.SPOKEN)
    local named =
      { pushed = "branch", pr_opened = "number", boss_felled = "boss", morning = "weekday" }
    local approval = require("yggdrasil.approval.actions")

    -- every role the script casts, one per stage of a character with an arc
    local function every_role()
      local roles = {}
      for region, entry in pairs(lore.script) do
        for _, stage in ipairs(approval.every_stage(entry)) do
          local name = region .. (stage.stage and "/" .. stage.stage or "")
          table.insert(roles, { region = name, role = stage.entry })
        end
      end
      return roles
    end

    it("gives every role at least two takes for every moment, without em dashes", function()
      for _, cast in ipairs(every_role()) do
        local region, role = cast.region, cast.role
        for _, moment in ipairs(moments) do
          local takes = role.takes[moment]
          assert.is_true((takes and #takes or 0) >= 2, region .. "." .. moment)
          for _, take in ipairs(takes) do
            assert.is_nil(take:find("—", 1, true), take)
          end
        end
      end
    end)

    it("subtitles every take of a role that speaks another language, and only those", function()
      for _, cast in ipairs(every_role()) do
        local region, role = cast.region, cast.role
        for moment, takes in pairs(role.takes) do
          for _, take in ipairs(takes) do
            local subtitle = actions.subtitle(take)
            local where = region .. "." .. moment .. ": " .. take
            assert.equal(role.language ~= nil, subtitle ~= nil and subtitle ~= "", where)
          end
        end
      end
    end)

    it("lets the character do the writing and the review, never Claude", function()
      local check = require("yggdrasil.voice.studio.actions.check")
      for _, cast in ipairs(every_role()) do
        local region, role = cast.region, cast.role
        for moment, takes in pairs(role.takes) do
          for _, take in ipairs(takes) do
            assert.is_true(check.in_character(take), region .. "." .. moment .. ": " .. take)
          end
        end
      end
    end)

    it("uses only holes each moment can fill, and markup the studio reads", function()
      local check = require("yggdrasil.voice.studio.actions.check")
      for _, cast in ipairs(every_role()) do
        local region, role = cast.region, cast.role
        for moment, takes in pairs(role.takes) do
          for _, take in ipairs(takes) do
            assert.is_true(check.holes_ok(take, moment), region .. "." .. moment .. ": " .. take)
          end
        end
      end
    end)

    it(
      "names what happened in a third take at a push, a PR, a felled boss and the morning",
      function()
        for _, cast in ipairs(every_role()) do
          local region, role = cast.region, cast.role
          for moment, hole in pairs(named) do
            local takes = table.concat(role.takes[moment], "\n")
            assert.truthy(takes:find("{" .. hole .. "}", 1, true), region .. "." .. moment)
          end
        end
      end
    )

    it("gives every optional moment a role has two takes at least", function()
      for _, cast in ipairs(every_role()) do
        for _, moment in ipairs(voice.OPTIONAL) do
          local takes = cast.role.takes[moment]
          assert.is_true(takes == nil or #takes >= 2, cast.region .. "." .. moment)
        end
      end
    end)

    it("lets a celebration say what the PR solved in one take at least", function()
      for _, cast in ipairs(every_role()) do
        for _, moment in ipairs(voice.CELEBRATIONS) do
          local takes = cast.role.takes[moment]
          if takes then
            local where = cast.region .. "." .. moment
            assert.is_true(#takes >= 2, where)
            assert.truthy(table.concat(takes, "\n"):find("{deed}", 1, true), where)
          end
        end
      end
    end)

    it(
      "tells every stage of a character who speaks as Claude where she stands, to her face",
      function()
        local personas = {}
        for _, region in ipairs(lore.regions) do
          personas[region.name] = region.claude and region.claude.persona
        end
        for region, entry in pairs(lore.script) do
          if personas[region] and entry.stages then
            for _, stage in ipairs(approval.STAGES) do
              local text = entry.stages[stage].persona
              assert.truthy(text, region .. "/" .. stage)
              assert.truthy(text:find("^You "), region .. "/" .. stage)
              assert.is_nil(text:find("—", 1, true), region .. "/" .. stage)
            end
          end
        end
      end
    )

    it("gives every stage of an arc its own brief and every scene two takes", function()
      for region, entry in pairs(lore.script) do
        if entry.arc then
          for _, stage in ipairs(approval.STAGES) do
            assert.truthy(entry.stages[stage].brief, region .. "/" .. stage)
          end
          -- each scene in every stage it can play in
          local scenes = {
            { "doubting", "thawing" },
            { "turned", "turned" },
            { "devoted", "devoted" },
            { "sealed", "guarded" },
            { "last_call", "guarded" },
            { "last_call", "thawing" },
            { "recalled_devoted", "guarded" },
            { "recalled_turned", "guarded" },
            { "recalled_sealed", "guarded" },
          }
          for _, pair in ipairs(scenes) do
            local scene, stage = pair[1], pair[2]
            local takes = entry.stages[stage].takes[scene] or {}
            assert.is_true(#takes >= 2, region .. "/" .. stage .. "." .. scene)
          end
        end
      end
    end)

    it("gives every boss of a ladder with a voice two takes at every boss moment", function()
      local check = require("yggdrasil.voice.studio.actions.check")
      for name, foe in pairs(lore.foes or {}) do
        assert.truthy(foe.voice, name)
        for _, moment in ipairs(voice.FOE) do
          local takes = foe.takes[moment] or {}
          assert.is_true(#takes >= 2, name .. "." .. moment)
          for _, take in ipairs(takes) do
            assert.is_nil(take:find("—", 1, true), take)
            assert.is_true(check.in_character(take), take)
            assert.is_true(check.holes_ok(take, moment), take)
          end
        end
      end
    end)

    it("casts a voice for every boss on a ladder when the franchise casts any", function()
      if not lore.foes then
        return
      end
      for region, ladder in pairs(lore.ladders or {}) do
        for _, name in ipairs(ladder) do
          assert.truthy(lore.foes[name], region .. ": " .. name)
        end
      end
    end)

    it("casts only regions the franchise has", function()
      local regions = {}
      for _, region in ipairs(lore.regions) do
        regions[region.name] = true
      end
      for region in pairs(lore.script) do
        assert.truthy(regions[region], region)
      end
    end)
  end)
end

describe("check", function()
  local check = require("yggdrasil.voice.studio.actions.check")

  it("refuses a fresh take where Claude writes Claire's commit", function()
    local take = "[hurried] Claude's writing your commit. I'll watch the hallway."
    assert.is_false(check.usable(take, "committing", {}))
    assert.is_true(
      check.usable("[hurried] Writing your commit. Watch the hallway.", "committing", {})
    )
  end)

  it("takes Malenia's direction first, a break and one closed tag", function()
    assert.is_true(check.markup_ok("[low] Rise. [break] <whisper>Inde waits.</whisper>"))
  end)

  it("refuses a direction in the middle of Claire's line", function()
    assert.is_false(check.markup_ok("Pushed. [grinning] Let's ride."))
  end)

  it("refuses a tag left open or one the studio cannot voice", function()
    assert.is_false(check.markup_ok("<whisper>Inde, come here."))
    assert.is_false(check.markup_ok("<shout>Inde!</shout>"))
  end)

  it("refuses two shaped words in one of Leon's lines", function()
    assert.is_false(check.markup_ok("<soft>Easy</soft>, <emphasis>Inde</emphasis>."))
  end)

  it("lets the day name any moment but the branch only a push", function()
    assert.is_true(check.holes_ok("Happy {weekday}, Inde.", "solved"))
    assert.is_false(check.holes_ok("Solved on {branch}.", "solved"))
    assert.is_true(check.holes_ok("{branch} is out.", "pushed"))
  end)

  it("hears the same words in another order as the same line", function()
    assert.equal(1, check.similarity("Coffee is ready, Inde.", "[soft] Inde, coffee is ready."))
  end)

  it("keeps a take that says something new to Claire", function()
    assert.is_true(check.new_enough("Your playlist is pushed.", { "Morning, Inde." }))
  end)

  it("refuses a take longer than the prompt allows", function()
    local long = ("love "):rep(check.MAX_WORDS + 1)
    assert.is_false(check.usable(long, "morning", {}))
  end)
end)

describe("writer context", function()
  local night_out = {
    repo = "terrasave",
    branch = "feature/anniversary-notes",
    weekday = "Friday",
    daypart = "night",
    song = { title = "Moon Song", artist = "Inde Navarrete" },
  }

  it("tells Claude where Claire works, when and what plays", function()
    local said = assert(writer.context_brief(night_out))
    assert.truthy(said:find("terrasave repository", 1, true))
    assert.truthy(said:find("feature/anniversary-notes", 1, true))
    assert.truthy(said:find("Friday night", 1, true))
    assert.truthy(said:find('"Moon Song" by Inde Navarrete', 1, true))
  end)

  it("warns that the lines are said again on other days", function()
    assert.truthy(writer.context_brief(night_out):find("never name the branch", 1, true))
  end)

  it("says nothing when nothing is known", function()
    assert.is_nil(writer.context_brief(nil))
    assert.is_nil(writer.context_brief({}))
  end)

  it("puts Malenia's evening into the prompt", function()
    local prompt = writer.prompt({
      character = "Malenia",
      world = "Elphael",
      moments = { "morning" },
      takes = {},
      fresh = {},
      context = { weekday = "Sunday", daypart = "evening" },
    })
    assert.truthy(prompt:find("it is Sunday evening", 1, true))
  end)
end)

describe("night baking", function()
  it("bakes at night while the editor rests at noon", function()
    assert.is_true(actions.night(12, true))
  end)

  it("bakes at night late in the evening and before dawn", function()
    assert.is_true(actions.night(23, false))
    assert.is_true(actions.night(2, false))
  end)

  it("keeps the day pace in the afternoon", function()
    assert.is_false(actions.night(15, false))
  end)

  it("bakes sooner at night than by day", function()
    assert.is_true(actions.bake_due(actions.NIGHT_BAKE_EVERY_MS, true))
    assert.is_false(actions.bake_due(actions.NIGHT_BAKE_EVERY_MS, false))
  end)

  local takes = {
    morning = { "[soft] Morning, Inde." },
    pushed = { "[proud] Pushed, Claire.", "[sly] {branch} is out." },
  }
  local heard = { ["[soft] Morning, Inde."] = true }

  local function has(text)
    return heard[text] == true
  end

  it("voices a moment nobody can hear yet before another take of a heard one", function()
    takes.morning[2] = "[warm] Coffee for two, Inde."
    local take = actions.next_to_bake_at_night({ "morning", "pushed" }, takes, {}, has, has)
    assert.equal("[proud] Pushed, Claire.", take)
    takes.morning[2] = nil
  end)

  it("never asks again for a take already on its way", function()
    local function on_its_way(text)
      return text == "[proud] Pushed, Claire." or has(text)
    end
    assert.is_nil(
      actions.next_to_bake_at_night({ "morning", "pushed" }, takes, {}, has, on_its_way)
    )
  end)

  it("finds the stage Shadowheart may reach tomorrow", function()
    local stages = { "guarded", "thawing", "turned", "devoted" }
    assert.equal("turned", actions.stage_after(stages, "thawing"))
    assert.is_nil(actions.stage_after(stages, "devoted"))
    assert.is_nil(actions.stage_after(stages, nil))
  end)
end)

describe("week stats", function()
  local thursday = { year = 2026, month = 12, day = 17, wday = 5 }

  it("names the week by its Monday", function()
    assert.equal("2026-12-14", budget.week_of(thursday))
    assert.equal("2026-12-14", budget.week_of({ year = 2026, month = 12, day = 20, wday = 1 }))
  end)

  it("counts Inde's plays and starts over on a new week", function()
    local ledger = budget.tally({}, "from_cache", "2026-12-14")
    ledger = budget.tally(ledger, "from_cache", "2026-12-14")
    assert.equal(2, budget.week_stats(ledger, "2026-12-14").from_cache)
    ledger = budget.tally(ledger, "drama", "2026-12-21")
    local fresh = budget.week_stats(ledger, "2026-12-21")
    assert.equal(0, fresh.from_cache)
    assert.equal(1, fresh.drama)
  end)

  it("gives the share played from the cache", function()
    assert.equal(75, budget.hit_rate({ from_cache = 3, voiced_live = 1 }))
    assert.is_nil(budget.hit_rate({ from_cache = 0, voiced_live = 0 }))
  end)

  it("never leaves less than nothing for the day", function()
    assert.equal(0, budget.left_today({ spent = 0.7 }, { daily = 0.5 }))
  end)

  it("tells the HUD what is left for Claire's dates", function()
    assert.equal(
      "$0.20 of Drama 3 left today, 75% played from the cache this week.",
      budget.hub_desc(0.2, 75)
    )
  end)
end)

describe("loudness", function()
  it("levels Malenia's take into another file at the cache's bitrate", function()
    local command = fish.loudnorm_command("vow.mp3", "vow.level.mp3")
    assert.equal("ffmpeg", command[1])
    assert.truthy(vim.tbl_contains(command, fish.LOUDNESS))
    assert.truthy(vim.tbl_contains(command, fish.BITRATE .. "k"))
    assert.equal("vow.level.mp3", command[#command])
  end)
end)
