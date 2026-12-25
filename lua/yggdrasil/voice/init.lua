-- The character of the week's region speaks up when something happens: tests, CI, a push, a boss,
-- a commit, a PR, a new region, the first nvim of the day, a merge cleared and waking from rest.
-- Lines live in each lore's voices.lua, a region without lines stays quiet. A region whose `spoken`
-- names clips says them out loud instead, and only then speaks at the moments in actions.SPOKEN.
-- vim.g.yggdrasil_voice = false silences them.
local actions = require("yggdrasil.voice.actions")

local M = {}

-- what was said last, any way it was said, for :Voice last
local said = nil

-- the voice speaking now ({ priority, id }, nil when quiet) and the one moment waiting for it
local speaking = nil
local waiting = nil
local voices_started = 0
-- the moments that came while the title screen's music or a travel played, said in order once it ends
local held = {}
-- the held moments the music already let go and the urgent ones a chain kept waiting, each one
-- waiting for the voice before it to end
local backlog = {}

-- the holes every moment can fill from the clock and the project, under the moment's own
local function with_context(vars)
  local root = require("yggdrasil.git").repo()
  local repo = root and vim.fn.fnamemodify(root, ":t") or nil
  return vim.tbl_extend("force", actions.context(os.date("*t") --[[@as osdate]], repo), vars or {})
end

-- the region's written lines at the stage of its character's arc, the same at every stage without one
local function staged_voices(voices, region)
  local entry = (voices or {})[region.name]
  return require("yggdrasil.approval.actions").staged(
    entry,
    require("yggdrasil.approval").stage(region)
  )
end

-- the written lines of a moment: the region's own, and every take of the role's script and fresh
-- ones as words, so new lines can be read when they cannot be heard. Moments only heard out loud
-- stay quiet without audio
local function written(region, moment, vars, as)
  if as then
    return require("yggdrasil.voice.studio").written(region, moment, vars, as) or {}
  end
  local voices = require("yggdrasil.franchise").current().voices
  local own = staged_voices(voices, region)
  local lines = vim.deepcopy((own or {})[moment] or {})
  if actions.written_moment(moment) then
    vim.list_extend(lines, require("yggdrasil.voice.studio").written(region, moment, vars) or {})
  end
  return lines
end

---Whether the region's character has words for a moment, written or in their script, so a caller
---can pick another moment when they have none.
---@param moment string
---@param as? string a boss cast in the lore's foes instead of the region's character
---@return boolean
function M.can_say(moment, as)
  if vim.g.yggdrasil_voice == false then
    return false
  end
  if as then
    local foe = require("yggdrasil.voice.studio").foe(as)
    return foe ~= nil and (foe.takes[moment] or {})[1] ~= nil
  end
  local region = require("yggdrasil.themes").current()
  local voices = require("yggdrasil.franchise").current().voices
  local own = (staged_voices(voices, region) or {})[moment]
  local role = require("yggdrasil.voice.studio").role(region)
  return (own ~= nil and #own > 0) or (role ~= nil and (role.takes[moment] or {})[1] ~= nil)
end

---The region's character's line for a moment, filled in, or nil when they have nothing to say.
---@param moment string like trial_passed, ci_failed, pushed or boss_felled
---@param vars table<string, string>|nil values for the line's holes, like branch or boss
---@param as? string a boss speaking instead of the region's character
---@return string|nil line
---@return string|nil character who says it
function M.line(moment, vars, as)
  if vim.g.yggdrasil_voice == false then
    return nil
  end
  local region = require("yggdrasil.themes").current()
  vars = with_context(vars)
  local lines = vim.tbl_map(function(line)
    return actions.fill(line, vars)
  end, written(region, moment, vars, as))
  lines = vim.tbl_filter(function(line)
    return not line:find("{%w+}")
  end, lines)
  local key = "written/" .. (as or region.name) .. "/" .. moment
  local line = actions.pick(lines, math.random(), require("yggdrasil.voice.recent").get(key))
  if not line then
    return nil
  end
  require("yggdrasil.voice.recent").note(key, line)
  return line, as or region.character
end

-- plays the region's clip for a moment and returns what it says, nil when it has none or no
-- sound can play right now
local function speak(region, moment, on_done, on_start, aloud)
  local voices = require("yggdrasil.franchise").current().voices
  local key = "clip/" .. region.name .. "/" .. moment
  local recent = require("yggdrasil.voice.recent")
  local own = { [region.name] = staged_voices(voices, region) }
  local clip, line = actions.clip(own, region.name, moment, math.random(), recent.get(key))
  if not clip then
    return nil
  end
  local sound = require("yggdrasil.sound")
  local dir = sound.folder() .. "/voices/" .. region.name
  local files = require("yggdrasil.utils").list_dir(dir)
  local file = actions.clip_file(files, clip, require("yggdrasil.sound.actions").EXTENSIONS)
  if not file or not sound.speak(dir .. "/" .. file, on_done, { force = aloud }) then
    return nil
  end
  on_start(true)
  recent.note(key, clip)
  return line
end

---Has the region's character say their line for a moment out loud when the region has a clip
---for it, and returns the words without showing them, for callers that place them themselves.
---@param moment string like trial_passed, ci_failed, pushed or boss_felled
---@param vars table<string, string>|nil values for the line's holes, like branch or boss
---@param on_done? fun() called once a spoken line is over (a Fish Audio take may still be on its
---way when this returns), never for a written one
---@param on_start? fun(heard: boolean, path?: string) called once the voice starts, false when it never will, so
---its words only show while it is heard
---@param current? fun(): boolean whether the moment still holds the voice, so a take still on its
---way from Fish Audio stays quiet once its moment no longer holds the voice
---@param as? string a boss speaking instead of the region's character, cast in the lore's foes
---@param words? string the exact line to say, instead of one picked for the moment
---@param aloud? boolean speaks out of focus too, for a line that follows one already heard
---@return string|nil line what they said or would say, nil when they have nothing
---@return string|nil character who says it
---@return boolean spoke whether the character said it out loud
---@return string? take original line including acting direction
function M.speak(moment, vars, on_done, on_start, current, as, words, aloud, fallback)
  on_start = on_start or function() end
  if vim.g.yggdrasil_voice == false then
    return nil, nil, false
  end
  local region = require("yggdrasil.themes").current()
  vars = with_context(vars)
  -- a role cast with a Fish Audio voice speaks through the studio, the recorded clips stay behind it
  local directed = words
  if not directed and vars.trial_seen then
    if vars.trial_seen == region.character then
      directed = vars.trial_reaction
    end
  elseif not directed and not as then
    directed = require("yggdrasil.voice.director").take(region, moment, vars)
  end
  if not directed and fallback then
    directed = fallback(region)
  end
  local studio = require("yggdrasil.voice.studio")
  if studio.dynamic and (not words or moment == "answered" or words:find("PR %d+")) then
    directed = studio.dynamic(region, moment, vars, as, directed) or directed
  end
  local performed, take =
    studio.perform(region, moment, vars, on_done, on_start, current, as, directed, aloud)
  if performed then
    return performed, as or region.character, true, take
  end
  if directed then
    local role = as and studio.foe(as) or studio.role(region)
    if not role or not vim.tbl_contains(role.banned, directed) then
      return require("yggdrasil.voice.studio.actions").plain(directed),
        as or region.character,
        false,
        directed
    end
  end
  if as then
    local line, character = M.line(moment, vars, as)
    return line, character, false
  end
  local spoken = speak(region, moment, on_done, on_start, aloud)
  if spoken then
    return actions.fill(spoken, vars), region.character, true
  end
  local line, character = M.line(moment, vars)
  return line, character, false
end

-- keeps a spoken line's words on screen until the voice is over: the returned function takes
-- them away a moment after it, and the cap takes them away if the voice never says it ended
local function hold(hide)
  local shown_at = vim.uv.now()
  vim.defer_fn(hide, actions.SHOWN_MAX_MS)
  return function()
    vim.defer_fn(hide, actions.linger(vim.uv.now() - shown_at))
  end
end

local say_now, deliver

---Counts a moment toward the week's approval and your health on the ladder without saying it,
---for one that happened while the character keeps quiet.
---@param moment string
function M.witness(moment, after_dialogue)
  require("yggdrasil.approval").witness(moment, after_dialogue)
  require("yggdrasil.ladder").witness(moment)
end

-- what happened counts toward the week's approval and your health on the ladder, said or not
local function witness(moment, opts)
  M.witness(moment, opts and opts.after_dialogue)
end

-- says the held moments one by one: each that speaks out loud holds the rest until its voice is
-- over
local function next_held()
  while #backlog > 0 do
    local entry = table.remove(backlog, 1)
    if deliver(entry.moment, entry.vars, entry.opts) then
      return
    end
  end
end

-- the voice is over: the moment waiting for it speaks if it still matters, then the held ones.
-- Only the voice speaking now lets the queue go, so the cap of a voice that already ended does nothing
local function voice_over(id)
  if not (speaking and speaking.id == id) then
    return
  end
  speaking = nil
  local next_moment = waiting
  waiting = nil
  vim.schedule(function()
    if next_moment and actions.still_fresh(next_moment.at, vim.uv.now(), next_moment.chained) then
      deliver(next_moment.moment, next_moment.vars, next_moment.opts)
    end
    if not speaking then
      next_held()
    end
  end)
end

-- how long a line that stayed written keeps the box to itself, nothing when no words are shown
local function reading_time(line, opts)
  if not line or opts.quiet then
    return 0
  end
  return actions.reading_ms(line, vim.g.yggdrasil_dialogue_reading_factor)
end

-- speaks a moment and hands back keep(hide), which holds the words until the voice is over (the
-- voice can end before speak returns, a clip that fails to decode, so keep releases at once then),
-- and when_heard(show), which shows them once the voice starts, never before it
local function speaking_line(moment, vars, opts)
  voices_started = voices_started + 1
  local id, before = voices_started, speaking
  speaking = { priority = actions.priority(moment), id = id }
  local over, release = false, nil
  local heard, pending, clip
  local line, character, spoke, take
  line, character, spoke, take = M.speak(
    moment,
    vars,
    function()
      over = true
      if heard == false then
        -- the voice never came and its words are written, the next line lets them be read
        vim.defer_fn(function()
          voice_over(id)
        end, reading_time(line, opts))
      else
        voice_over(id)
      end
      if release then
        release()
      end
    end,
    function(started, path)
      heard, clip = started, path
      if pending then
        local show = pending
        pending = nil
        vim.schedule(function()
          show(started, path)
        end)
      end
    end,
    function()
      return speaking ~= nil and speaking.id == id
    end,
    opts.as,
    opts.line,
    opts.aloud,
    function(region)
      local joke = require("yggdrasil.voice.banter").pick(moment, region, opts)
      if joke then
        opts.face, opts.next = joke.face, joke.next
        return joke.line
      end
    end
  )
  if not spoke and speaking and speaking.id == id then
    speaking = before
  end
  -- nothing cuts a voice, so one that never says it ended (a hung request, a lost player) lets
  -- the queue go here instead of keeping everyone quiet
  if spoke then
    vim.defer_fn(function()
      voice_over(id)
    end, actions.SHOWN_MAX_MS)
  end
  local function keep(hide)
    release = hold(hide)
    if over then
      release()
    end
  end
  local function when_heard(show)
    if heard == nil then
      pending = show
      return
    end
    show(heard, clip)
  end
  return line, character, spoke, keep, when_heard, take
end

-- the moment chained after another (opts.next): it waits for the voice before it, never losing its
-- place to another moment, or for the words before it to be read when they stayed written. After a
-- voice it speaks out of focus too: a new PR opens the browser while the boss still talks
local function follow(next_moment, spoke, wait_ms)
  if not next_moment then
    return
  end
  if next_moment.opts and next_moment.opts.continuation then
    next_moment.opts.generation = voices_started
  else
    witness(next_moment.moment, next_moment.opts)
  end
  if spoke then
    waiting = vim.tbl_extend("force", next_moment, {
      at = vim.uv.now(),
      chained = true,
      opts = vim.tbl_extend("force", next_moment.opts or {}, { aloud = true }),
    })
    return
  end
  vim.defer_fn(function()
    deliver(next_moment.moment, next_moment.vars, next_moment.opts)
  end, wait_ms)
end

-- shows a line's words, written or while its voice is heard, and calls over(line) once it is done
local function show_line(line, character, face, spoke, voice, over, lead)
  local dialogue = require("yggdrasil.voice.dialogue")
  local function write()
    dialogue.write(character, line, face, lead)
    vim.defer_fn(over, actions.reading_ms(line, vim.g.yggdrasil_dialogue_reading_factor))
  end
  if not spoke then
    return write()
  end
  -- the words wait for the voice: shown while it is heard, or written when it never comes
  voice.when_heard(function(heard, path)
    if not heard then
      return write()
    end
    local hide = dialogue.speak(character, line, face, lead, path)
    voice.keep(function()
      hide()
      over()
    end)
  end)
end

-- calls on_over(line) the first time only: a voice's end and its cap both reach it
local function once_over(on_over, line)
  local called = false
  return function()
    if on_over and not called then
      called = true
      on_over(line)
    end
  end
end

-- says a moment now: out loud with its words held until the voice ends, or written
function say_now(moment, vars, opts)
  opts = vim.tbl_extend("force", {}, opts or {})
  local line, character, spoke, keep, when_heard, take = speaking_line(moment, vars, opts)
  follow(opts.next, spoke, reading_time(line, opts))
  local over = once_over(opts.on_over, line)
  local face = opts.face or require("yggdrasil.voice.avatar").expression(moment, take)
  if line then
    said = { character = character, moment = moment, line = line, spoke = spoke }
    require("yggdrasil.engine").emit("Reaction", {
      character = character,
      face = face,
      moment = moment,
      line = line,
    })
  end
  if not line or (spoke and opts.quiet) then
    vim.schedule(over)
    return spoke
  end
  show_line(line, character, face, spoke, { keep = keep, when_heard = when_heard }, over, opts.lead)
  return spoke
end

---Has the region's character say their line for a moment: out loud when the region has a clip
---for it (sounds/<franchise>/voices/<region>/), written otherwise, both in the dialogue box under
---their name, apart from the notifications. A spoken line stays on screen until its voice is over,
---whether the clip is cached or still on its way from Fish Audio. A moment only heard out loud
---stays quiet without its clip. While a character speaks nobody cuts them: an aside stays quiet
---and anything else waits its turn (the newest, unless a louder one already waits).
---@param moment string like trial_passed, ci_failed, pushed or boss_felled
---@param vars table<string, string>|nil values for the line's holes, like branch or boss
---@param opts? { after_dialogue?: fun(play_scene: fun()), quiet?: boolean, as?: string, line?: string, aloud?: boolean, on_over?: fun(line: string|nil), next?: { moment: string, vars?: table, opts?: table } }
---quiet leaves the spoken words off screen, for moments that already show something of their own
---(the rest, the title screen). as has a boss cast in the lore's foes speak instead of the region's
---character, next is said right after this one, whatever else comes in between. line is said word for
---word instead of a picked one. aloud speaks out of focus too, set on its own for a next that
---follows a voice. on_over runs once the line left the screen, right away when there
---were no words to show, and never for a moment that lost its turn in the queue
---@return boolean spoke whether the character said it out loud, or will once the voice ends
function M.say(moment, vars, opts)
  witness(moment, opts)
  -- Record the outcome before a busy voice queue can replace the announcement.
  if
    vars
    and vars.trial_root
    and (moment == "trial_passed" or moment == "trial_failed")
    and vim.g.yggdrasil_voice ~= false
  then
    local region = require("yggdrasil.themes").current()
    vars = vim.tbl_extend("force", vars, { trial_seen = region.character })
    vars.trial_reaction = require("yggdrasil.voice.director").take(region, moment, vars)
  end
  return deliver(moment, vars, opts)
end

-- the title's music announces the franchise and a travel owns the screen, nobody talks over them.
-- Only a module already loaded can be playing, so the voice never loads them
local function hushed()
  local title = package.loaded["yggdrasil.title"]
  local signpost = package.loaded["yggdrasil.signpost"]
  return (title and title.music_playing()) or (signpost and signpost.traveling()) or false
end

-- says a moment now, later or never, by what holds the screen and the voice already speaking
function deliver(moment, vars, opts)
  if
    opts
    and opts.continuation
    and (
      opts.generation ~= voices_started
      or hushed()
      or require("yggdrasil.franchise").name() ~= "elizabeth"
      or require("yggdrasil.themes").current().name ~= opts.continuation
    )
  then
    return false
  end
  if hushed() then
    held = actions.hold(held, { moment = moment, vars = vars, opts = opts })
    return true
  end
  local admission = actions.admit(speaking and speaking.priority, moment)
  if admission == "drop" then
    return false
  end
  if admission == "queue" then
    local incoming = { moment = moment, vars = vars, opts = opts, at = vim.uv.now() }
    local after
    waiting, after = actions.enqueue(waiting, incoming)
    if after then
      backlog = actions.hold(backlog, after)
    end
    return true
  end
  return say_now(moment, vars, opts)
end

---What a character said last, any way they said it.
---@return { character: string, moment: string, line: string, spoke: boolean }|nil
function M.last()
  return said
end

-- the day the character last said good morning, so the greeting comes once a day
local MORNING_FILE = vim.fn.stdpath("state") .. "/yggdrasil_morning"
-- after the HUD is up and the title screen started, whose music holds the greeting until it ends
local MORNING_DELAY_MS = 4000
-- a breath between the title's music or a travel ending and the first character speaking
local AFTER_TITLE_MS = 300

-- the title's music or the travel ended: the moments held for it speak in the order they came, the first one
-- now and each next one once the voice before it is over
local function release_held()
  for _, entry in ipairs(held) do
    backlog = actions.hold(backlog, entry)
  end
  held = {}
  vim.defer_fn(function()
    if not speaking then
      next_held()
    end
  end, AFTER_TITLE_MS)
end

local function greet_once_a_day()
  local today = tostring(os.date("%Y-%m-%d"))
  local ok, lines = pcall(vim.fn.readfile, MORNING_FILE, "", 1)
  if not actions.morning_due(ok and lines[1] or nil, today) then
    return
  end
  require("yggdrasil.utils").write_state(MORNING_FILE, { today })
  M.say("morning")
end

---Greets you on the first nvim of the day, in the voice of the day's character, and opens the
---voice studio.
function M.setup()
  require("yggdrasil.voice.studio").setup()
  require("yggdrasil.voice.avatar").setup()
  require("yggdrasil.voice.dialogue").setup()
  local group = vim.api.nvim_create_augroup("yggdrasil_voice", { clear = true })
  require("yggdrasil.voice.director").setup(group)
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "YggdrasilTitleMusicOver", "YggdrasilTravelOver" },
    callback = release_held,
  })
  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    once = true,
    callback = function()
      vim.defer_fn(greet_once_a_day, MORNING_DELAY_MS)
    end,
  })
end

return M
