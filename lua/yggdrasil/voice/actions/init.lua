local M = {}

-- every moment a character speaks up for, :checkhealth asks each region for all of them
-- holes: {branch} for ci, pushed and committed, {boss} for boss_felled, {number} for pr_opened
M.MOMENTS = {
  "trial_passed",
  "trial_failed",
  "ci_passed",
  "ci_failed",
  "pushed",
  "boss_felled",
  "committed",
  "pr_opened",
  "region_arrived",
  "morning",
  "conflicts_cleared",
  "woke",
}

-- moments only heard out loud: a region speaks at them when it has a clip for them, and stays
-- quiet otherwise, so :checkhealth asks no region for them
M.SPOKEN = {
  "lesson_started",
  "lesson_done",
  "solved",
  "solved_twice",
  "solved_thrice",
  "solve_failed",
  "hint",
  "boss_appeared",
  "resting",
  "expedition",
  "traveled",
  "committing",
  "pr_drafting",
  "trial_started",
  "claude_asked",
  "map_opened",
  "bestiary_opened",
  "chronicle_opened",
  "message_written",
  "title_shown",
  "claude_summoned",
  "claude_waiting",
  "claude_compacted",
  "claude_wrapped",
}

-- the scenes of a character's arc (yggdrasil/approval), played once a week by the regions that
-- have one, so neither :checkhealth nor the script spec asks the others for them
M.SCENES = require("yggdrasil.approval.actions").SCENES

-- what a new PR is celebrated with, one moment per kind of work (yggdrasil/deed), said by the
-- characters who have words for them, the rest say pr_opened or boss_felled as always
M.CELEBRATIONS = require("yggdrasil.deed.actions").moments()

-- a skill's work is done (yggdrasil/summon/actions/skills), said by the characters who have words
-- for it, the rest stay quiet
M.SKILLS = vim.tbl_map(function(skill)
  return skill.moment
end, vim.tbl_values(require("yggdrasil.summon.actions.skills").SKILLS))
table.sort(M.SKILLS)

-- what the character says about the work she did as Claude (yggdrasil/summon), said by the
-- characters who take Claude's voice and have words for it, the rest stay quiet
M.CLAUDE_WORK = {
  "claude_failed",
  "claude_tests_passed",
  "claude_tests_failed",
  "claude_committed",
  "claude_pushed",
  "claude_pr_opened",
  "claude_todos_done",
  "claude_subagent",
  "claude_while_away",
}

-- what she says about the rest of your day in the editor, said by the characters who have words
-- for it, the rest stay quiet. Holes: {feat} for feat_unlocked, {rank} for expedition_done,
-- {count} for review_arrived, review_requested and conflicts_found, {song} for song_noticed
M.COMPANION = {
  "feat_unlocked",
  "expedition_done",
  "review_arrived",
  "review_requested",
  "conflicts_found",
  "song_noticed",
}

-- the character bringing you back after today's boss on the ladder killed you (yggdrasil/ladder)
M.REVIVED = "revived"

-- what the week's bosses say in their own voice (yggdrasil/ladder): entering the day, striking
-- you, killing you and falling
M.FOE = { "boss_entered", "boss_struck", "boss_won", "boss_fell" }

-- every moment a character may have words for without being asked by :checkhealth or the specs
M.OPTIONAL = vim.list_extend(
  vim.list_extend(
    vim.list_extend(vim.list_extend(vim.deepcopy(M.SCENES), M.CELEBRATIONS), { M.REVIVED }),
    M.FOE
  ),
  vim.list_extend(vim.list_extend(vim.deepcopy(M.SKILLS), M.CLAUDE_WORK), M.COMPANION)
)

---Whether a moment can show written words when no voice says it: the ones in MOMENTS, the
---optional ones (an arc's scenes, a PR's celebrations, a revival), never the ones only heard out
---loud.
---@param moment string
---@return boolean
function M.written_moment(moment)
  return vim.tbl_contains(M.MOMENTS, moment) or vim.tbl_contains(M.OPTIONAL, moment)
end

-- how loud a moment is: while a voice speaks a louder moment takes the place in line before a
-- quieter one, and an aside stays quiet. Nobody is ever cut. Moments not listed are NORMAL
M.URGENT, M.NORMAL, M.ASIDE = 3, 2, 1
M.PRIORITY = {
  spirit_review = M.ASIDE,
  editor_done = M.ASIDE,
  editor_idle = M.ASIDE,
  editor_todo = M.ASIDE,
  editor_plugin = M.ASIDE,
  trial_passed = M.URGENT,
  trial_failed = M.URGENT,
  ci_passed = M.URGENT,
  ci_failed = M.URGENT,
  boss_felled = M.URGENT,
  boss_appeared = M.URGENT,
  pr_opened = M.URGENT,
  conflicts_cleared = M.URGENT,
  solved = M.URGENT,
  solved_twice = M.URGENT,
  solved_thrice = M.URGENT,
  solve_failed = M.URGENT,
  lesson_done = M.URGENT,
  doubting = M.URGENT,
  turned = M.URGENT,
  devoted = M.URGENT,
  sealed = M.URGENT,
  last_call = M.URGENT,
  answered = M.URGENT,
  recalled_devoted = M.URGENT,
  recalled_turned = M.URGENT,
  recalled_sealed = M.URGENT,
  shipped_fix = M.URGENT,
  shipped_feature = M.URGENT,
  shipped_release = M.URGENT,
  shipped_polish = M.URGENT,
  revived = M.URGENT,
  boss_won = M.URGENT,
  boss_fell = M.URGENT,
  claude_failed = M.URGENT,
  claude_tests_failed = M.URGENT,
  claude_pr_opened = M.URGENT,
  expedition_done = M.URGENT,
  conflicts_found = M.URGENT,
  song_noticed = M.ASIDE,
  claude_committed = M.ASIDE,
  claude_pushed = M.ASIDE,
  claude_todos_done = M.ASIDE,
  claude_subagent = M.ASIDE,
  trial_started = M.ASIDE,
  committing = M.ASIDE,
  pr_drafting = M.ASIDE,
  claude_asked = M.ASIDE,
  claude_summoned = M.ASIDE,
  claude_compacted = M.ASIDE,
  claude_wrapped = M.ASIDE,
  map_opened = M.ASIDE,
  bestiary_opened = M.ASIDE,
  chronicle_opened = M.ASIDE,
  message_written = M.ASIDE,
  title_shown = M.ASIDE,
  resting = M.ASIDE,
}

-- a moment waiting for the voice before it goes stale past this, it no longer says what just happened
M.QUEUE_TTL_MS = 10000

---How loud a moment is.
---@param moment string
---@return integer
function M.priority(moment)
  return M.PRIORITY[moment] or M.NORMAL
end

---What a new moment does: play when nobody is speaking, otherwise wait for the voice to end or stay
---quiet. A voice is never cut, however loud the new moment is.
---@param speaking integer|nil the priority of the voice speaking, nil when nobody is
---@param moment string the new moment
---@return "play"|"queue"|"drop"
function M.admit(speaking, moment)
  if not speaking then
    return "play"
  end
  if M.priority(moment) == M.ASIDE then
    return "drop"
  end
  return "queue"
end

---The moment that waits for the voice: the newest, unless the one already waiting is louder or
---chained to the voice speaking, which never loses its place.
---@param waiting { moment: string, chained?: boolean }|nil the moment waiting now
---@param incoming { moment: string } the new one
---@return { moment: string } next the one that speaks after the voice
---@return { moment: string }|nil after an urgent one that found the place taken by a chain, to say
---once the chain is over
function M.enqueue(waiting, incoming)
  if waiting and waiting.chained then
    return waiting, M.priority(incoming.moment) == M.URGENT and incoming or nil
  end
  if waiting and M.priority(waiting.moment) > M.priority(incoming.moment) then
    return waiting
  end
  return incoming
end

---Adds a moment to the ones held while the title screen's music plays, in the order they came and
---once per moment (the newest vars win), so every character speaks after the music, not over it.
---@param held { moment: string, vars?: table }[] the moments held so far
---@param incoming { moment: string, vars?: table } the new one
---@return { moment: string, vars?: table }[]
function M.hold(held, incoming)
  local kept = vim.tbl_filter(function(entry)
    return entry.moment ~= incoming.moment
  end, held)
  kept[#kept + 1] = incoming
  return kept
end

---Whether a moment that waited is still worth saying. One chained to the voice before it always is,
---however long that voice took.
---@param queued_at number when it started waiting, in ms
---@param now number in ms
---@param chained? boolean
---@return boolean
function M.still_fresh(queued_at, now, chained)
  return chained == true or now - queued_at <= M.QUEUE_TTL_MS
end

-- lines kept in memory per moment, so a line comes back only after the others had their turn
M.RECENT_SIZE = 4

---Picks one of the lines, avoiding the ones said most recently while there are others to say.
---@param lines string[]|nil
---@param roll number between 0 and 1, where in the list to land
---@param recent string|string[]|nil the line said last, or the lines said lately, newest first
---@return string|nil
function M.pick(lines, roll, recent)
  lines = lines or {}
  if #lines == 0 then
    return nil
  end
  recent = type(recent) == "string" and { recent } or recent or {}
  -- at least one line always stays in play, the oldest memory gives way first
  local avoid = {}
  for index = 1, math.min(#recent, #lines - 1) do
    avoid[recent[index]] = true
  end
  local fresh = vim.tbl_filter(function(line)
    return not avoid[line]
  end, lines)
  if #fresh == 0 then
    fresh = lines
  end
  return fresh[math.min(#fresh, math.floor(roll * #fresh) + 1)]
end

---The lines said lately with a new one in front, at most RECENT_SIZE.
---@param recent string[]|nil newest first
---@param line string the line just said
---@return string[]
function M.remember(recent, line)
  local kept = { line }
  for _, said in ipairs(recent or {}) do
    if said ~= line and #kept < M.RECENT_SIZE then
      table.insert(kept, said)
    end
  end
  return kept
end

local DAYPARTS = {
  { until_hour = 5, name = "night" },
  { until_hour = 12, name = "morning" },
  { until_hour = 18, name = "afternoon" },
  { until_hour = 22, name = "evening" },
  { until_hour = 24, name = "night" },
}

---The holes every moment can fill, from the clock and the project: {weekday}, {daypart} and {repo}.
---@param date { hour: integer, wday: integer } like os.date("*t")
---@param repo string|nil the project's folder name
---@return table<string, string>
function M.context(date, repo)
  local weekdays = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
  local daypart = "night"
  for _, part in ipairs(DAYPARTS) do
    if date.hour < part.until_hour then
      daypart = part.name
      break
    end
  end
  local vars = { weekday = weekdays[date.wday], daypart = daypart }
  if repo and repo ~= "" then
    vars.repo = vim.trim((repo:gsub("^%.", ""):gsub("[%-_.]+", " ")))
  end
  return vars
end

-- a written line stays at least this long in the dialogue box, and a spoken one too
M.SHOWN_MIN_MS = 4000
-- and a moment after the voice ends, so the last words can still be read
M.LINGER_MS = 1200
-- a voice that never says it ended (a hung request, a lost player) lets go of its words here
M.SHOWN_MAX_MS = 60000

-- a written line stays a little longer for every character it has, so a long one can be read
M.READ_MS_PER_CHAR = 45

---How long a written line stays in the dialogue box: long enough to read it, never under the
---shortest stay.
---@param line string
---@param factor? number reading time multiplier, from 0.5 to 3
---@return integer
function M.reading_ms(line, factor)
  local scale = math.max(0.5, math.min(3, tonumber(factor) or 1))
  local normal = math.max(M.SHOWN_MIN_MS, vim.fn.strchars(line) * M.READ_MS_PER_CHAR)
  return math.floor(normal * scale)
end

--- Resolves the presentation preference, retaining the current layout by default.
---@param mode? string
---@return string
function M.dialogue_mode(mode)
  if mode == "compact" or mode == "cinematic" then
    return mode
  end
  return "immersive"
end

---How long a spoken line waits to leave the dialogue box once the voice is over.
---@param shown_ms number how long it has been on screen
---@return integer
function M.linger(shown_ms)
  return math.max(M.LINGER_MS, M.SHOWN_MIN_MS - math.floor(shown_ms))
end

---Tells whether today's first greeting is still due, from the day the last one was said.
---@param said_on string|nil the day of the last greeting, as YYYY-MM-DD
---@param today string as YYYY-MM-DD
---@return boolean
function M.morning_due(said_on, today)
  return vim.trim(said_on or "") ~= today
end

---Fills the {name} holes of a line, leaving the ones it has no value for.
---@param line string
---@param vars table<string, string>|nil
---@return string
function M.fill(line, vars)
  return (line:gsub("{(%w+)}", function(key)
    return vars and vars[key] or nil
  end))
end

---The line the character of a region says for a moment, nil when they have nothing for it.
---@param voices table|nil lines by region name, then by moment
---@param region string region name
---@param moment string like trial_passed or pushed
---@param roll number between 0 and 1
---@param last string|nil the line said last time
---@return string|nil
function M.line(voices, region, moment, roll, last)
  local lines = ((voices or {})[region] or {})[moment]
  return M.pick(lines, roll, last)
end

---The clip the character of a region says out loud for a moment, with its words. A region's
---`spoken` maps each moment to its clips, by file name (without extension) to what it says.
---@param voices table|nil lines by region name, then by moment, plus the region's spoken
---@param region string region name
---@param moment string like morning or solved
---@param roll number between 0 and 1
---@param last string|string[]|nil the clips played last, newest first
---@return string|nil clip file name without extension
---@return string|nil line what the clip says
function M.clip(voices, region, moment, roll, last)
  local clips = (((voices or {})[region] or {}).spoken or {})[moment] or {}
  local names = vim.tbl_keys(clips)
  table.sort(names)
  local name = M.pick(names, roll, last)
  return name, name and clips[name]
end

---The file a clip plays among the files of a region's voice folder, nil when it is missing.
---@param files string[] file names in sounds/<franchise>/voices/<region>
---@param clip string file name without extension
---@param extensions table<string, boolean> the audio extensions a player takes
---@return string|nil
function M.clip_file(files, clip, extensions)
  for _, file in ipairs(files) do
    local stem, extension = file:match("^(.+)%.(%w+)$")
    if stem == clip and extensions[extension:lower()] then
      return file
    end
  end
  return nil
end

-- the preferred share of the editor, unless the title or available rows need more room
M.DIALOGUE_SHARE = 0.6
-- the preferred minimum, so a short line still reads as a box
M.DIALOGUE_MIN_WIDTH = 24
-- empty rows between the box and the statusline
M.DIALOGUE_GAP = 1

---Returns the space left inside a dialogue frame, or zero when it cannot fit.
---@param columns integer
---@param lines integer
---@param bottom_rows integer
---@return integer width
---@return integer height
function M.dialogue_room(columns, lines, bottom_rows)
  return math.max(0, columns - 2), math.max(0, lines - bottom_rows - M.DIALOGUE_GAP - 2)
end

local function split_word(word, limit)
  if vim.fn.strdisplaywidth(word) <= limit then
    return { word }
  end
  local pieces, piece = {}, ""
  for i = 0, vim.fn.strchars(word, true) - 1 do
    local char = vim.fn.strcharpart(word, i, 1, true)
    if vim.fn.strdisplaywidth(piece .. char) > limit then
      table.insert(pieces, piece)
      piece = ""
    end
    piece = piece .. char
  end
  table.insert(pieces, piece)
  return pieces
end

---Wraps dialogue in terminal cells, keeping explicit line breaks and accents intact.
---@param line string
---@param limit integer at least two cells
---@return string[]
function M.dialogue_wrap(line, limit)
  local shown = {}
  for _, paragraph in ipairs(vim.split(line, "\n", { plain = true })) do
    local current = ""
    for word in paragraph:gmatch("%S+") do
      for _, piece in ipairs(split_word(word, limit)) do
        local candidate = current == "" and piece or (current .. " " .. piece)
        if vim.fn.strdisplaywidth(candidate) > limit then
          table.insert(shown, current)
          candidate = piece
        end
        current = candidate
      end
    end
    table.insert(shown, current)
  end
  return shown
end

local function frame(shown, width, columns, lines, bottom_rows)
  return {
    row = lines - bottom_rows - M.DIALOGUE_GAP - #shown - 2,
    col = math.floor((columns - width - 2) / 2),
    width = width,
    height = #shown,
    lines = shown,
  }
end

---Places dialogue with a cell of padding on each side, when the room has at least 4 cells and 1 row.
---@param line string what the character says
---@param title string|nil the decorated character name, without surrounding spaces
---@param columns integer the editor's width
---@param lines integer the editor's height
---@param bottom_rows integer rows taken under the box (statusline and command line)
---@return { row: integer, col: integer, width: integer, height: integer, lines: string[] }
function M.dialogue_place(line, title, columns, lines, bottom_rows)
  local room, height = M.dialogue_room(columns, lines, bottom_rows)
  local minimum =
    math.min(room, math.max(M.DIALOGUE_MIN_WIDTH, vim.fn.strdisplaywidth(title or "") + 4))
  local width = math.min(room, math.max(minimum, math.floor(columns * M.DIALOGUE_SHARE)))
  local words = M.dialogue_wrap(line, width - 2)
  if #words > height and width < room then
    width = room
    words = M.dialogue_wrap(line, width - 2)
  end
  local shown, widest = {}, minimum
  for i = 1, math.min(height, #words) do
    local text = words[i]
    if i == height and #words > height then
      text = require("yggdrasil.ui.text").fit(text .. "…", width - 2)
    end
    table.insert(shown, " " .. text)
    widest = math.max(widest, vim.fn.strdisplaywidth(text) + 2)
  end
  return frame(shown, widest, columns, lines, bottom_rows)
end

---Places the portrait and words inside the same frame, with room around both.
---@param line string
---@param columns integer
---@param lines integer
---@param bottom_rows integer
---@param title? string decorated character name
---@param mode? string presentation preference
---@return table|nil
function M.avatar_place(line, columns, lines, bottom_rows, title, mode)
  mode = M.dialogue_mode(mode)
  if mode == "compact" or columns < 80 or lines < 24 then
    return
  end
  local room, max_height = M.dialogue_room(columns, lines, bottom_rows)
  local cinematic = mode == "cinematic" and columns >= 104 and lines >= 30
  local preferred = cinematic and 92 or 76
  local width = math.min(
    room,
    math.max(
      math.min(preferred, math.floor(columns * 0.75)),
      vim.fn.strdisplaywidth(title or "") + 4
    )
  )
  local face_width, face_height = 12, 6
  if cinematic then
    face_width, face_height = 16, 8
  end
  local inset = 1 + face_width + 2
  local words = M.dialogue_wrap(line, width - inset - 1)
  local height = math.max(face_height, #words) + 2
  if height > math.min(cinematic and 16 or 12, max_height) then
    return
  end
  local shown = {}
  local offset = math.floor((height - #words) / 2)
  for i = 1, height do
    shown[i] = (" "):rep(inset) .. (words[i - offset] or "")
  end
  local place = frame(shown, width, columns, lines, bottom_rows)
  return vim.tbl_extend("force", place, {
    anchor = {
      row = math.floor((height - face_height) / 2),
      col = 1,
      width = face_width,
      height = face_height,
      zindex = 201,
    },
  })
end

return M
