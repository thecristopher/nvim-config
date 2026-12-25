-- Pure logic of the studio's writer: the prompt that asks the model for fresh takes in a character's
-- voice, and how its answer joins the takes the role already has.
local check = require("yggdrasil.voice.studio.actions.check")
local studio = require("yggdrasil.voice.studio.actions")

local M = {}

-- moments asked for in one run, so a run stays short and every moment gets its turn
M.MOMENTS_PER_RUN = 8
-- fresh takes kept per moment, the oldest without audio leave first
M.MAX_FRESH = 6
-- candidates asked per moment, the first one that passes the checks is kept
M.CANDIDATES = 3

-- what happened at each moment, in the words the prompt uses
M.CONTEXT = {
  trial_started = "his test suite just started running",
  trial_passed = "every test in his suite passed",
  trial_failed = "his tests failed",
  committing = "you are writing his commit message for him",
  committed = "his commit was saved",
  pushed = "his branch was pushed to the remote",
  pr_drafting = "you are writing his pull request for him",
  pr_opened = "his pull request was opened",
  ci_passed = "CI passed on his branch",
  ci_failed = "CI failed on his branch",
  conflicts_cleared = "he resolved every merge conflict",
  lesson_started = "a coding lesson (back to basics) is starting",
  solved = "he solved an exercise of the lesson",
  solved_twice = "he solved two exercises in a row",
  solved_thrice = "he solved three exercises in a row",
  solve_failed = "his answer to an exercise was wrong",
  hint = "he bought a hint for the exercise",
  lesson_done = "the lesson is over",
  boss_appeared = "he created a new branch of work and its boss appeared",
  boss_felled = "he opened the PR of his branch and its boss fell",
  title_shown = "the title screen of the editor is showing",
  morning = "he opened the editor for the first time today",
  region_arrived = "he chose this character's place for today",
  traveled = "he switched to another repository",
  resting = "the editor went idle and he is taking a break",
  woke = "he came back to the keyboard after a break",
  expedition = "a silent focus session (an expedition) is starting",
  map_opened = "he opened the map of the project",
  bestiary_opened = "he opened the bestiary of errors he has defeated",
  chronicle_opened = "he opened the chronicle of his past days",
  message_written = "he left a message on a line of code, like the messages on the ground in Souls games",
  claude_asked = "he asked you to review his pull request",
  claude_summoned = "he opened Claude, his coding partner, in a panel beside his code",
  claude_waiting = "Claude, his coding partner, stopped and needs his answer before going on",
  claude_compacted = "Claude, his coding partner, ran out of room and is summarizing the conversation",
  claude_wrapped = "Claude, his coding partner, finished a long piece of work for him",
  claude_while_away = "he came back from a break, and while he was away you finished {turns} of his work, {files} changed",
  shipped_fix = "his pull request fixes {deed}, a bug is gone",
  shipped_feature = "his pull request delivers {deed}, something new",
  shipped_release = "his pull request releases {deed}, a whole release ships",
  shipped_polish = "his pull request polishes {deed}, a cleanup that makes the code better",
  ticket_analyzed = "you just finished analyzing his Jira ticket {ticket}: you recommend priority {priority} and {developer} to take it",
  ticket_implemented = "you just finished implementing his ticket {ticket} with him, {files} changed and waiting for his review",
  pr_reviewed = "you just finished reviewing pull request {number} for him, your verdict: {verdict}",
  boss_entered = "you are the boss of the day and you have just arrived to fight him",
  boss_struck = "you just hit him, one of his tests or his CI failed",
  boss_won = "you just killed him, his health ran out",
  boss_fell = "he just defeated you",
  revived = "the boss of the day just killed him and you bring him back to life",
  doubting = "she has just started to doubt her old allegiance because of him, a once in a week scene",
  turned = "she has just turned from her old allegiance for him, a once in a week scene",
  devoted = "she has just given herself to him for good, a once in a week scene",
  sealed = "the week ended before she turned, she stays in the dark until Monday, a once in a week scene",
  last_call = "it is Friday afternoon and she has not turned yet, tomorrow her old allegiance keeps her, a once in a week scene",
  recalled_devoted = "a new week starts her arc over, and she half remembers last week, when she was his for good, a once in a week scene",
  recalled_turned = "a new week starts her arc over, and she half remembers last week, when she turned for him, a once in a week scene",
  recalled_sealed = "a new week starts her arc over, and she half remembers last week, when she stayed in the dark, a once in a week scene",
  feat_unlocked = "he just unlocked a feat, a trophy kept forever, named {feat}",
  expedition_done = "his focus block just ended, ranked {rank} from S to D",
  review_arrived = "{count} new review comments just landed on his pull request",
  review_requested = "a teammate just asked him to review {count} more pull requests",
  conflicts_found = "a merge left conflict markers in {count} of his files",
  song_noticed = "the song {song} just started playing while he works, a passing remark",
}

---The section of a voice sheet about one character, from its heading to the next one.
---@param markdown string a voice sheet from docs/voices
---@param character string like Claire Redfield or Magik
---@return string|nil
function M.sheet_section(markdown, character)
  local first = vim.split(character, " ", { plain = true })[1]
  local sections = vim.split(markdown, "\n## ", { plain = true })
  for _, section in ipairs(sections) do
    local heading = section:match("^[^\n]*")
    if heading:find(character, 1, true) or heading:find(first, 1, true) then
      return "## " .. section
    end
  end
  return nil
end

---The moments to write for next: the ones with the fewest fresh takes, in the script's order.
---@param moments string[] in the script's order
---@param fresh table<string, string[]> the studio's fresh takes by moment
---@param count integer how many to pick
---@return string[]
function M.moments_to_write(moments, fresh, count)
  local ranked = vim.deepcopy(moments)
  local position = {}
  for index, moment in ipairs(moments) do
    position[moment] = index
  end
  table.sort(ranked, function(a, b)
    local fewer_a, fewer_b = #(fresh[a] or {}), #(fresh[b] or {})
    if fewer_a ~= fewer_b then
      return fewer_a < fewer_b
    end
    return position[a] < position[b]
  end)
  return vim.list_slice(ranked, 1, count)
end

-- what each shared hole says, so a take knows when it can use one
local SHARED = {
  weekday = "the day of the week, like Monday",
  daypart = "morning, afternoon, evening or night",
  repo = "the project's name, read as words",
}

-- the holes a moment can use, the one that says what happened first
local function hole_brief(moment)
  local lines = {}
  for _, hole in ipairs(studio.HOLES[moment] or {}) do
    table.insert(
      lines,
      ("  Say the real {%s} with that exact hole in one candidate at least."):format(hole)
    )
  end
  local shared = vim.tbl_map(function(hole)
    return ("{%s} (%s)"):format(hole, SHARED[hole])
  end, studio.SHARED_HOLES)
  table.insert(lines, "  You may also use " .. table.concat(shared, ", ") .. ".")
  return lines
end

-- one moment of the prompt: what happened, the holes it may use and the takes to never repeat
local function moment_brief(moment, takes, fresh)
  local lines = { ("- %s: %s."):format(moment, M.CONTEXT[moment] or moment) }
  if not moment:match("^scene_") and moment ~= "affinity_banter" then
    vim.list_extend(lines, hole_brief(moment))
  end
  for _, take in ipairs(vim.list_extend(vim.deepcopy(takes or {}), fresh or {})) do
    table.insert(lines, "  Already said: " .. take)
  end
  return table.concat(lines, "\n")
end

-- the languages a role can speak in other than the English it is read in
M.LANGUAGES = { ja = "Japanese" }

-- a role that speaks another language says every line in it and shows Cris the English subtitle
local function language_brief(language)
  local name = language and M.LANGUAGES[language]
  if not name then
    return nil
  end
  return table.concat({
    ("This character speaks only %s out loud, and Cris reads an English subtitle."):format(name),
    ("- Write every line as: the [direction] in English, the words in natural spoken %s in the character's voice,%sthen the English subtitle."):format(
      name,
      require("yggdrasil.voice.studio.actions").SUBTITLE
    ),
    ("- The %s part holds no English and the subtitle no %s, no direction and no tags. Holes like {branch} go in both, as they are."):format(
      name,
      name
    ),
    "- The rules above about length, rhythm and what to avoid read on the subtitle.",
  }, "\n")
end

-- the takes Cris banned, the kind of line never to write again
local function banned_brief(banned)
  if not banned or #banned == 0 then
    return nil
  end
  local lines = { "He disliked these lines, never write anything like them:" }
  for _, take in ipairs(banned) do
    table.insert(lines, "- " .. take)
  end
  return table.concat(lines, "\n")
end

-- every fact the context brief may name, in the order it reads
local function context_facts(context)
  local facts = {}
  if context.repo then
    table.insert(facts, "he works in the " .. context.repo .. " repository")
  end
  if context.branch then
    table.insert(facts, "on the branch " .. context.branch)
  end
  if context.weekday and context.daypart then
    table.insert(facts, ("it is %s %s"):format(context.weekday, context.daypart))
  end
  if context.song and context.song.title then
    local by = context.song.artist and context.song.artist ~= "" and (" by " .. context.song.artist)
      or ""
    table.insert(facts, ('he is listening to "%s"%s'):format(context.song.title, by))
  end
  return facts
end

---What the writer is told about where Cris is right now, so the lines fit his night. Only names,
---the hour and the song, never what a file says.
---@param context { repo?: string, branch?: string, weekday?: string, daypart?: string, song?: { title: string, artist?: string } }|nil
---@return string|nil brief, nil when nothing is known
function M.context_brief(context)
  local facts = context and context_facts(context) or {}
  if #facts == 0 then
    return nil
  end
  return table.concat({
    "Where he is right now: " .. table.concat(facts, ", ") .. ".",
    "Let it set the mood of these lines. They are kept and said again on other days, so never name the branch or the song outright, write {repo} or {branch} where the moment allows those holes.",
  }, "\n")
end

---The prompt that asks the model for one fresh take per moment in a character's voice.
---@param brief { character: string, world: string, sheet: string|nil, bond: string|nil, moments: string[], takes: table<string, string[]>, fresh: table<string, string[]>, banned?: string[], language?: string, context?: table, extra?: string }
---@return string
function M.prompt(brief)
  local parts = {
    ("You write the spoken lines of %s (%s), the voice that reacts out loud to a developer named Cris while he works in Neovim."):format(
      brief.character,
      brief.world
    ),
  }
  if brief.sheet then
    table.insert(parts, "Who the character is and how they talk:\n" .. brief.sheet)
  end
  if brief.bond then
    table.insert(parts, "The relationship:\n" .. brief.bond:gsub("{character}", brief.character))
  end
  local now = M.context_brief(brief.context)
  if now then
    table.insert(parts, now)
  end
  table.insert(
    parts,
    table.concat({
      "Rules for every line:",
      "- English, at most 25 words, said to him out loud.",
      "- Sound like a person talking, not a notification: the character's own rhythm, contractions, a run on when they're excited, trailing off, cutting themselves short. Only characters whose sheet says they speak in short clipped lines do.",
      "- Let him recognize what happened, but react to it the way the character would. Never open by reporting it (tests passed, commit saved, the map, exercise solved).",
      "- None of the habits that give a writer away: chains of one or two word fragments, a 'not X, Y' contrast, lists of three, a tidy closing quip or moral, a word repeated as a fake correction.",
      "- Call him Cris only now and then, a pet name the character uses is fine too.",
      "- Fish Audio Drama 3 markup: one [direction] at the start written the way you'd say it to an actor, at most one <emphasis>word</emphasis> or <whisper>words</whisper>, and [break] for a pause.",
      "- New ideas only: never repeat or paraphrase a line marked as already said, nor each other.",
      "- You do the work yourself: you write his commit, draft his pull request and review it. Never mention Claude, an AI or an assistant.",
      "- No em dashes, no quotes around the line.",
    }, "\n")
  )
  if brief.extra then
    table.insert(parts, brief.extra)
  end
  local spoken_in = language_brief(brief.language)
  if spoken_in then
    table.insert(parts, spoken_in)
  end
  local banned = banned_brief(brief.banned)
  if banned then
    table.insert(parts, banned)
  end
  local moments = {}
  for _, moment in ipairs(brief.moments) do
    table.insert(moments, moment_brief(moment, brief.takes[moment], brief.fresh[moment]))
  end
  table.insert(parts, "Moments:\n" .. table.concat(moments, "\n"))
  table.insert(
    parts,
    ("Answer with only a JSON object mapping each moment name to an array of %d different candidate lines, best first, nothing else."):format(
      M.CANDIDATES
    )
  )
  return table.concat(parts, "\n\n")
end

-- the candidates the model answered for a moment, one line or a list of them
local function candidates(answer)
  if type(answer) == "string" then
    return { answer }
  end
  return type(answer) == "table" and answer or {}
end

---The fresh takes in the model's answer, the first candidate per moment that passes the checks, the
---rest thrown away.
---@param stdout string|nil the answer, a JSON object possibly wrapped in prose or a code fence
---@param moments string[] the moments that were asked
---@param known? table<string, string[]> what each moment already has, banned takes too, so a
---paraphrase of one never joins
---@param subtitled? boolean the role speaks a language it is not read in, every take carries a subtitle
---@return table<string, string>
function M.parse(stdout, moments, known, subtitled, seeds)
  local json = (stdout or ""):match("%b{}")
  local ok, data = pcall(vim.json.decode, json or "")
  if not ok or type(data) ~= "table" then
    return {}
  end
  local takes = {}
  for _, moment in ipairs(moments) do
    for _, candidate in ipairs(candidates(data[moment])) do
      local seed = seeds and seeds[moment]
      local kind = seed and "pr_opened" or moment
      if
        check.usable(candidate, kind, (known or {})[moment], subtitled)
        and (not seed or require("yggdrasil.voice.studio.variants").valid(seed, candidate))
        and not candidate:find("%c")
        and (
          moment ~= "affinity_banter"
          or require("yggdrasil.voice.studio.actions.scene").decode(candidate)
        )
      then
        takes[moment] = vim.trim(candidate)
        break
      end
    end
  end
  return takes
end

-- drops takes from the front until the list fits, the oldest without audio first
local function trim(list, has_audio)
  while #list > M.MAX_FRESH do
    local doomed = 1
    for index, take in ipairs(list) do
      if not has_audio(take) then
        doomed = index
        break
      end
    end
    table.remove(list, doomed)
  end
  return list
end

---Adds new takes to a role's fresh ones, keeping at most MAX_FRESH per moment, newest last. The
---oldest take nobody voiced yet leaves first, so paid audio is not thrown away while a take without
---any could go instead.
---@param fresh table<string, string[]> the role's fresh takes by moment
---@param new table<string, string> one take per moment
---@param has_audio? fun(take: string): boolean whether a take is voiced, none are when nil
---@return table<string, string[]>
function M.merge(fresh, new, has_audio)
  has_audio = has_audio or function()
    return false
  end
  local merged = vim.deepcopy(fresh or {})
  for moment, take in pairs(new) do
    local list = merged[moment] or {}
    if not vim.tbl_contains(list, take) then
      table.insert(list, take)
    end
    merged[moment] = trim(list, has_audio)
  end
  return merged
end

---Joins two libraries of fresh takes, by role then moment, the way an import adds to what is here.
---A take banned here never comes back with an import.
---@param here table<string, table<string, string[]>>
---@param incoming table<string, table<string, string[]>>
---@param banned? table<string, string[]> raw takes banned per role
---@return table<string, table<string, string[]>>
function M.join(here, incoming, banned)
  local joined = vim.deepcopy(here or {})
  for role, moments in pairs(incoming or {}) do
    local never = studio.without(moments, (banned or {})[role])
    local merged = joined[role] or {}
    for moment, takes in pairs(never) do
      for _, take in ipairs(takes) do
        merged = M.merge(merged, { [moment] = take })
      end
    end
    joined[role] = merged
  end
  return joined
end

return M
