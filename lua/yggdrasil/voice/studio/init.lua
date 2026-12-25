-- Write text independently from Fish. Only selected lines need audio by default.
local actions = require("yggdrasil.voice.studio.actions")
local budget = require("yggdrasil.voice.studio.actions.budget")
local fish = require("yggdrasil.voice.studio.fish")
local store = require("yggdrasil.voice.studio.store")
local recent = require("yggdrasil.voice.recent")
local voice_actions = require("yggdrasil.voice.actions")

local M = {}

-- how old the known balance may get before the wallet is read again
local BALANCE_TTL_S = 1800

local baking = false
local timer = nil
-- when the baker last asked for a take, its pace depends on the hour and the rest
local last_bake = 0
-- callbacks waiting on each take Fish Audio is voicing, by the file it lands in, so a take asked
-- twice (the baker and a moment, two moments) is paid once
local inflight = {}
local pending_foe
-- the take said last, for :Voice last and :Voice ban
local last = nil

local function limits()
  return budget.limits({
    daily = vim.g.yggdrasil_studio_daily,
    monthly = vim.g.yggdrasil_studio_monthly,
    floor = vim.g.yggdrasil_studio_floor,
    writes = vim.g.yggdrasil_studio_writes,
  })
end

local function enabled()
  return vim.g.yggdrasil_studio ~= false
end

-- every moment in the order the script reads, the ones a role has takes for
local function order(takes)
  local all = vim.list_extend(vim.deepcopy(voice_actions.MOMENTS), voice_actions.SPOKEN)
  vim.list_extend(all, voice_actions.OPTIONAL)
  return vim.tbl_filter(function(moment)
    return takes[moment] ~= nil
  end, all)
end

-- the script takes recorded by hand in the repo's voice folder, take to the clip's path
local function recorded(region, takes)
  local dir = require("yggdrasil.sound").folder() .. "/voices/" .. region.name
  local files = require("yggdrasil.utils").list_dir(dir)
  local found = actions.recorded(takes, files, require("yggdrasil.sound.actions").EXTENSIONS)
  return vim.tbl_map(function(file)
    return dir .. "/" .. file
  end, found)
end

---The role a region plays in the studio, nil when the franchise has no script for it.
---@param region table a region from yggdrasil.themes
---@param at_stage? string a stage of the character's arc other than the one reached, to bake ahead
---@return table|nil role { key, franchise, character, world, bond, voice, takes, order, recorded, stage }
function M.role(region, at_stage)
  local franchise = require("yggdrasil.franchise")
  local lore = franchise.current()
  -- a character with an arc speaks from the stage her approval reached, each stage its own role
  local stage = at_stage or require("yggdrasil.approval").stage(region)
  local script =
    require("yggdrasil.approval.actions").staged((lore.script or {})[region.name], stage)
  if not script then
    return nil
  end
  local key = franchise.name() .. "/" .. region.name .. (stage and "/" .. stage or "")
  local banned = store.banned()[key] or {}
  return {
    key = key,
    franchise = franchise.name(),
    character = region.character,
    region = region,
    world = region.title or lore.title,
    bond = actions.bond(lore.coach and lore.coach.bond or nil, script.brief),
    voice = script.voice,
    -- the language the role speaks in when it is not the one it is read in, its takes carry subtitles
    language = script.language,
    takes = actions.without(script.takes, banned),
    banned = banned,
    order = order(script.takes or {}),
    -- found from the whole script, a clip's name is its take's place there
    recorded = recorded(region, script.takes or {}),
    stage = stage,
  }
end

---The role a boss plays in the studio, cast in the lore's `foes` by name, nil when it has no voice.
---@param name string the boss's name, like Ketheric Thorm
---@return table|nil role
function M.foe(name)
  local franchise = require("yggdrasil.franchise")
  local lore = franchise.current()
  local cast = (lore.foes or {})[name]
  if not cast then
    return nil
  end
  local key = franchise.name() .. "/foe/" .. name
  local banned = store.banned()[key] or {}
  return {
    key = key,
    franchise = franchise.name(),
    character = name,
    world = lore.title,
    voice = cast.voice,
    takes = actions.without(cast.takes, banned),
    banned = banned,
    order = order(cast.takes or {}),
    recorded = {},
  }
end

-- the role that speaks: the boss named by `as`, else the region's character
local function speaker(region, as)
  if as then
    return M.foe(as)
  end
  return M.role(region)
end

-- the audio a take has: the clip recorded in the repo first, then the cache
local function audio(role, text)
  return role.recorded[text] or store.cached(role.voice, text)
end

local function this_week()
  return budget.week_of(os.date("*t") --[[@as osdate]])
end

-- counts one more of a week's tallies in the ledger read again now
local function tally(name)
  store.update(function(data)
    return budget.tally(data, name, this_week())
  end)
end

-- writes what a voicing cost into the ledger read again now, so a balance read meanwhile survives
-- Holds expire after the network timeout so a killed editor cannot reserve credit forever.
local function reserve(role, text, done)
  local bytes = #actions.spoken(text)
  store.update(function(ledger)
    if ledger.mode ~= "live" or not enabled() then
      return nil
    end
    local now = os.time()
    local held = 0
    ledger.pending = ledger.pending or {}
    for path, job in pairs(ledger.pending) do
      if now >= job.expires then
        ledger.pending[path] = nil
      else
        held = held + job.cost
      end
    end
    local available = vim.deepcopy(ledger)
    available.spent = (available.spent or 0) + held
    available.month_spent = (available.month_spent or 0) + held
    if available.balance then
      available.balance = available.balance - held
    end
    local model = budget.model(available, bytes, limits())
    local out = store.path(role.voice, model, text)
    for _, candidate in ipairs({ budget.PAID, budget.FREE }) do
      local path = store.path(role.voice, candidate, text)
      if ledger.pending[path] then
        return nil, { out = path, waiting = true }
      end
    end
    if vim.uv.fs_stat(out) then
      return nil, { out = out, cached = true }
    end
    ledger.pending[out] =
      { expires = now + 90, cost = model == budget.PAID and budget.cost(bytes) or 0 }
    return ledger, { out = out, model = model }
  end, done)
end

local function settle(model, text, out, outcome, done)
  store.update(function(ledger)
    if ledger.pending then
      ledger.pending[out] = nil
    end
    if outcome == "ok" then
      ledger = budget.tally(ledger, model == budget.PAID and "drama" or "free", this_week())
      if model == budget.PAID then
        ledger = budget.spend(ledger, #actions.spoken(text))
      end
    elseif outcome == "broke" then
      ledger.broke = ledger.day
    end
    return ledger
  end, done)
end

-- hands a voiced take to everyone waiting on it
local function deliver(out, path)
  local waiting = inflight[out] or {}
  inflight[out] = nil
  for _, cb in ipairs(waiting) do
    cb(path)
  end
end

---Voices a take with the model the budget allows, falling back to the free one when the account
---has no credit, and hands the cached path over. A take already on its way is never asked twice.
---@param role table
---@param text string
---@param cb fun(path: string|nil)
local function voice_take(role, text, cb)
  local key = store.key()
  if not key then
    return cb(nil)
  end
  reserve(role, text, function(ok, job)
    if not ok or not job then
      return cb(nil)
    end
    local out = job.out
    if job.cached then
      return cb(out)
    end
    if job.waiting then
      if inflight[out] then
        table.insert(inflight[out], cb)
        return
      end
      -- The other instance owns the request. Reuse its result up to the playback deadline.
      local function check(left)
        if vim.uv.fs_stat(out) then
          return cb(out)
        end
        if left == 0 then
          return cb(nil)
        end
        vim.defer_fn(function()
          check(left - 1)
        end, 200)
      end
      return check(20)
    end
    inflight[out] = { cb }
    fish.voice(
      { key = key, voice = role.voice, model = job.model, text = text, out = out },
      function(outcome)
        settle(job.model, text, out, outcome, function(saved)
          if saved and outcome == "broke" and job.model == budget.PAID then
            local waiting = inflight[out]
            inflight[out] = nil
            for _, waiter in ipairs(waiting) do
              voice_take(role, text, waiter)
            end
            return
          end
          deliver(out, outcome == "ok" and out or nil)
        end)
      end
    )
  end)
end

---Whether a take is being voiced right now.
---@param role table
---@param text string
---@return boolean
local function voicing(role, text)
  for _, model in ipairs({ budget.PAID, budget.FREE }) do
    if inflight[store.path(role.voice, model, text)] then
      return true
    end
  end
  return false
end

local function live()
  return enabled() and store.ledger().mode == "live" and store.key() ~= nil
end

---Voices lines ahead of time, so the one that ends up said plays at once. Lines with audio cost
---nothing, and the budget picks the model of the rest like any other take.
---@param region table a region from yggdrasil.themes
---@param lines string[]
function M.prepare(region, lines)
  if vim.g.yggdrasil_studio_preload ~= true then
    return
  end
  local role = M.role(region)
  if not (live() and role and role.voice and require("yggdrasil.sound").audible()) then
    return
  end
  for _, line in ipairs(lines) do
    if not audio(role, line) and not vim.tbl_contains(role.banned, line) then
      voice_take(role, line, function() end)
    end
  end
end

local function speakable(vars)
  if not (vars and vars.branch) then
    return vars
  end
  return vim.tbl_extend("force", vars, { branch = actions.speakable_branch(vars.branch) })
end

-- plays a take's audio and says whether it started, or lets the words go at once when there is
-- nothing to play
local function play(path, on_done, on_start, aloud)
  if path and require("yggdrasil.sound").speak(path, on_done, { force = aloud }) then
    return on_start(true, path)
  end
  on_start(false)
  vim.schedule(on_done)
end

-- voices a take on the spot and plays it only if it arrives while its moment still matters and
-- still holds the voice, a late one stays cached for the next time and its words go without
-- a voice
local function voice_now(role, take, on_done, on_start, current, aloud)
  local started = vim.uv.hrtime()
  local asked_at = vim.uv.now()
  local resolved = false
  local function answer(path)
    if resolved then
      return
    end
    resolved = true
    require("yggdrasil.engine").duration("voice.live", started, not path)
    if path and enabled() and actions.on_time(vim.uv.now() - asked_at, not current()) then
      return play(path, on_done, on_start, aloud)
    end
    on_start(false)
    vim.schedule(on_done)
  end
  vim.defer_fn(function()
    answer(nil)
  end, actions.LATE_MS)
  voice_take(role, take, answer)
end

-- Prefer a validated writer take even in text-only mode. Bind variables locally.
function M.dynamic(region, moment, vars, as, original)
  if not enabled() then
    return
  end
  local role = speaker(region, as)
  if not role then
    return
  end
  if as and role.takes[moment] then
    pending_foe = role
  end
  if original then
    moment, vars = require("yggdrasil.voice.studio.variants").lookup(original, region)
  elseif not role.takes[moment] then
    return
  end
  require("yggdrasil.voice.studio.writer").observe(role, moment)
  local fresh = (store.library()[role.key] or {})[moment]
  if not fresh or #fresh == 0 then
    return
  end
  local lines = actions.pool({}, fresh, speakable(vars), moment)
  if original then
    lines = vim.tbl_filter(function(line)
      return not vim.tbl_contains(role.banned, line)
    end, lines)
  end
  local key = "dynamic/" .. role.key .. "/" .. moment
  local history = recent.get(key) or {}
  if #lines == 1 and history[1] == lines[1] then
    recent.note(key, "")
    return
  end
  local take = voice_actions.pick(lines, math.random(), history)
  if take then
    recent.note(key, take)
  end
  return take
end

-- the lines a moment can say, with their audio and where each came from
local function lines_for(role, moment, vars)
  local fresh = (store.library()[role.key] or {})[moment]
  local lines, eventful, origin = actions.pool(role.takes[moment], fresh, speakable(vars), moment)
  local cached = {}
  for _, line in ipairs(lines) do
    cached[line] = audio(role, line)
  end
  return lines, eventful, origin, cached
end

---Says a moment out loud in the role's cast voice: a cached take at once, or one nobody has heard
---voiced on the spot. Returns the words to show, nil when the studio has nothing to say so the
---recorded clips and the written lines take over.
---@param region table a region from yggdrasil.themes
---@param moment string
---@param vars table<string, string>|nil
---@param on_done? fun() called once the take is over, or right away when it could not play, so
---the words leave the screen with the voice
---@param on_start? fun(heard: boolean, path?: string) called once the take starts playing, false when it never will
---@param current? fun(): boolean whether the moment still holds the voice, a take voiced on the spot
---that arrives once its moment no longer holds the voice stays quiet
---@param as? string a boss speaking instead of the region's character
---@param directed? string contextual line with direction
---@param aloud? boolean speaks out of focus too, for a line that follows one already heard
---@return string|nil, string?
function M.perform(region, moment, vars, on_done, on_start, current, as, directed, aloud)
  on_done = on_done or function() end
  on_start = on_start or function() end
  current = current or function()
    return true
  end
  local role = enabled() and speaker(region, as)
  if not (role and role.voice and require("yggdrasil.sound").audible({ force = aloud })) then
    return nil
  end
  local lines, eventful, origin, cached = lines_for(role, moment, vars)
  if directed and not vim.tbl_contains(role.banned, directed) then
    lines, eventful, origin, cached =
      { directed },
      { [directed] = true },
      { [directed] = directed },
      { [directed] = audio(role, directed) }
  end
  local recent_key = role.key .. "/" .. moment
  local take, voice_first, prefetch = actions.choose(lines, cached, {
    roll = math.random(),
    fresh_roll = math.random(),
    last = recent.get(recent_key),
    can_voice = live(),
    eventful = eventful,
  })
  if not take then
    return nil
  end
  recent.note(recent_key, take)
  last = { role = role, moment = moment, take = origin[take], line = take }
  if prefetch and vim.g.yggdrasil_studio_preload == true then
    voice_take(role, prefetch, function() end)
  end
  if voice_first then
    tally("voiced_live")
    voice_now(role, take, on_done, on_start, current, aloud)
  else
    tally("from_cache")
    play(cached[take], on_done, on_start, aloud)
  end
  return actions.plain(take), take
end

---A take of the moment that already has audio, picked at random, for a player outside the editor
---that can neither wait on Fish Audio nor queue behind another voice.
---@param region table a region from yggdrasil.themes
---@param moment string
---@param vars table<string, string>|nil
---@return string|nil path the take's audio, nil when none of its takes has any
---@return string|nil words what it says, without its direction
function M.cached_line(region, moment, vars)
  local role = enabled() and M.role(region)
  if not (role and role.voice) then
    return nil, nil
  end
  local lines, _, _, cached = lines_for(role, moment, vars)
  local heard = vim.tbl_filter(function(line)
    return cached[line] ~= nil
  end, lines)
  if #heard == 0 then
    return nil, nil
  end
  local line = heard[math.random(#heard)]
  return cached[line], actions.plain(line)
end

---The words a moment can show written in the region's role when no voice says it, nil when the
---franchise has no script for it.
---@param region table a region from yggdrasil.themes
---@param moment string
---@param vars table<string, string>|nil
---@param as? string a boss speaking instead of the region's character
---@return string[]|nil
function M.written(region, moment, vars, as)
  local role = enabled() and speaker(region, as)
  if not role then
    return nil
  end
  local fresh = (store.library()[role.key] or {})[moment]
  return actions.written(role.takes[moment], fresh, vars)
end

---What the studio said last: who, at which moment, the take as written and as heard.
---@return { character: string, moment: string, take: string, line: string }|nil
function M.last()
  if not last then
    return nil
  end
  return {
    character = last.role.character,
    moment = last.moment,
    take = last.take,
    line = last.line,
  }
end

---Bans the take said last: it is never said or written again, its audio goes, a fresh take with
---it leaves the library, and the writer is told to write nothing like it.
---@return string|nil take what was banned, nil when nothing was said yet
function M.ban_last()
  if not last then
    return nil
  end
  local key, take = last.role.key, last.take
  local banned = store.banned()
  banned[key] = banned[key] or {}
  if not vim.tbl_contains(banned[key], take) then
    table.insert(banned[key], take)
  end
  store.save_banned(banned)
  local library = store.library()
  if library[key] then
    library[key] = actions.without(library[key], { take })
    store.save_library(library)
  end
  store.forget(last.role.voice, last.line)
  last = nil
  return take
end

local function refresh_balance(force)
  local key = store.key()
  local ledger = store.ledger()
  if
    not key or (not force and ledger.balance_at and os.time() - ledger.balance_at < BALANCE_TTL_S)
  then
    return
  end
  fish.balance(key, function(balance)
    if not balance then
      return
    end
    store.update(function(fresh)
      fresh.balance, fresh.balance_at = balance, os.time()
      return fresh
    end)
  end)
end

-- Serialize the text quota across editors. No audio key is needed.
local function write_more(role)
  local ledger = store.ledger()
  if
    not role
    or not require("yggdrasil.voice.studio.author").available()
    or require("yggdrasil.voice.studio.writer").busy()
    or not budget.writer_due(ledger, limits())
  then
    return
  end
  store.update(function(data)
    if not budget.writer_due(data, limits()) or os.time() - (data.last_write or 0) < 1800 then
      return nil
    end
    data.last_write = os.time()
    data.writes = (data.writes or 0) + 1
    return data, true
  end, function(ok, allowed)
    if ok and allowed then
      require("yggdrasil.voice.studio.writer").write(role, function() end)
    end
  end)
end

-- the role's next take still waiting for paid audio, nil when every one has it. At night a moment
-- with no audio at all goes first
local function pending_take(role, night)
  local fresh = store.library()[role.key] or {}
  local function has_paid(text)
    return role.recorded[text] ~= nil or store.has_paid(role.voice, text) or voicing(role, text)
  end
  if not night then
    return actions.next_to_bake(role.order, role.takes, fresh, has_paid)
  end
  for _, line in ipairs(require("yggdrasil.voice.director").upcoming(role)) do
    if not vim.tbl_contains(role.banned or {}, line) and not has_paid(line) then
      return line
    end
  end
  return actions.next_to_bake_at_night(role.order, role.takes, fresh, function(text)
    return audio(role, text) ~= nil
  end, has_paid)
end

-- the roles worth caching now: the region's character, at night the stage of her arc she may reach
-- tomorrow too, then the week's bosses from today's on
local function roles_to_bake(night)
  local region = require("yggdrasil.themes").current()
  local roles = { M.role(region) }
  local ahead = night
    and roles[1]
    and actions.stage_after(require("yggdrasil.approval.actions").STAGES, roles[1].stage)
  if ahead then
    table.insert(roles, M.role(region, ahead))
  end
  for _, name in ipairs(require("yggdrasil.ladder").foes()) do
    table.insert(roles, M.foe(name))
  end
  return vim.tbl_filter(function(role)
    return role.voice ~= nil
  end, roles)
end

-- Optional preload shares the same reservations as on-demand playback.
local function bake_next(roles, night)
  local role, take
  for _, candidate in ipairs(roles) do
    role, take = candidate, pending_take(candidate, night)
    if take then
      break
    end
  end
  if not take then
    return
  end
  if not budget.paid_allowed(store.ledger(), #take, limits()) then
    return
  end
  baking = true
  voice_take(role, take, function()
    baking = false
  end)
end

local function resting()
  local ok, rest = pcall(require, "yggdrasil.rest")
  return ok and rest.resting() or false
end

-- the night pace: what is left of the day's paid budget goes to tomorrow's takes while the editor
-- rests or late at night, and the pace drops back the tick the rest ends
local function night_now()
  return actions.night(os.date("*t").hour --[[@as integer]], resting())
end

local next_write = 0
local function bake_tick()
  if not enabled() or vim.g.yggdrasil_voice == false or #vim.api.nvim_list_uis() == 0 then
    return
  end
  if os.time() >= next_write then
    next_write = os.time() + 300
    local current = M.role(require("yggdrasil.themes").current())
    local count = store.ledger().writes or 0
    if current and pending_foe and pending_foe.franchise == current.franchise and count == 1 then
      write_more(pending_foe)
    else
      write_more(current)
    end
  end
  if vim.g.yggdrasil_studio_preload ~= true or baking or not live() then
    return
  end
  local night = night_now()
  if not actions.bake_due(vim.uv.now() - last_bake, night) then
    return
  end
  last_bake = vim.uv.now()
  refresh_balance(false)
  bake_next(roles_to_bake(night), night)
end

---Starts the baker that caches takes in the background, ticking at the night pace and baking at
---the pace of the hour.
function M.start()
  if timer or not enabled() then
    return
  end
  last_bake = vim.uv.now()
  timer = assert(vim.uv.new_timer())
  timer:start(
    actions.NIGHT_BAKE_EVERY_MS,
    actions.NIGHT_BAKE_EVERY_MS,
    vim.schedule_wrap(bake_tick)
  )
end

---Sets how the studio reaches Fish Audio: live voices new takes, local plays only what is cached.
---@param mode "live"|"local"
function M.set_mode(mode)
  store.update(function(data)
    data.mode = mode
    return data
  end, function(ok)
    if not ok then
      vim.notify("Could not save voice mode", vim.log.levels.ERROR, { title = "Voice" })
    end
  end)
end

---Writes fresh takes for the region in use right now, whatever today's count.
---@param cb fun(added: integer)
function M.write_now(cb)
  local role = M.role(require("yggdrasil.themes").current())
  if not role then
    return cb(0)
  end
  require("yggdrasil.voice.studio.writer").write(role, cb)
end

---The studio's state for the region in use: mode, money and how much of the role is voiced.
---@return string[]
function M.status()
  local ledger = store.ledger()
  local lines = {
    ("Writer: %s (%d/%d automatic batches today)"):format(
      require("yggdrasil.voice.studio.author").available() and "Codex" or "offline",
      ledger.writes or 0,
      limits().writes
    ),
    ("Mode: %s%s"):format(ledger.mode, store.key() and "" or " (no Fish Audio key)"),
    ("Spent today: $%.3f of $%.2f, this month $%.3f"):format(
      ledger.spent or 0,
      limits().daily,
      ledger.month_spent or 0
    ),
    ("Balance: %s"):format(ledger.balance and ("$%.2f"):format(ledger.balance) or "unknown"),
    ("Monthly cap: %s"):format(limits().monthly and ("$%.2f"):format(limits().monthly) or "unset"),
    ("Model now: %s"):format(live() and budget.model(ledger, 120, limits()) or "cached only"),
  }
  local role = M.role(require("yggdrasil.themes").current())
  if not (role and role.voice) then
    return vim.list_extend(lines, { "This role has no cast voice yet" })
  end
  local fresh = store.library()[role.key] or {}
  local authored = vim.tbl_count(fresh)
  fresh.affinity_banter = nil
  local voiced, total = actions.coverage(role.takes, fresh, function(text)
    return audio(role, text) ~= nil
  end)
  return vim.list_extend(lines, {
    ("%s: %d of %d takes voiced"):format(role.character, voiced, total),
    ("Generated dialogue: %d scene or event pools"):format(authored),
    ("Audio preload: %s"):format(vim.g.yggdrasil_studio_preload == true and "on" or "off"),
  })
end

local function minutes_ago(at)
  return math.floor((os.time() - at) / 60)
end

local function balance_line(ledger)
  if not ledger.balance then
    return "Balance: unknown, Fish Audio's wallet has not answered yet"
  end
  return ("Balance: $%.2f, read from Fish Audio %d min ago"):format(
    ledger.balance,
    minutes_ago(ledger.balance_at or os.time())
  )
end

---What the studio spent and how its takes played this week: the balance, today's paid budget, the
---takes played from the cache against the ones voiced on the spot, and Drama 3 against the free
---model. Asks the wallet again in the background, so the next look has a fresh balance.
---@return string[]
function M.stats()
  if live() then
    refresh_balance(true)
  end
  local ledger = store.ledger()
  local week = budget.week_stats(ledger, this_week())
  local rate = budget.hit_rate(week)
  return {
    balance_line(ledger),
    ("Today: $%.3f spent, $%.3f of $%.2f left for Drama 3"):format(
      ledger.spent or 0,
      budget.left_today(ledger, limits()),
      limits().daily
    ),
    ("This month: $%.3f"):format(ledger.month_spent or 0),
    ("This week (since %s):"):format(this_week()),
    ("  played from the cache %d, voiced on the spot %d%s"):format(
      week.from_cache,
      week.voiced_live,
      rate and (" (%d%% from the cache)"):format(rate) or ""
    ),
    ("  voiced by Drama 3 %d, by the free model %d"):format(week.drama, week.free),
    vim.g.yggdrasil_studio_preload == true and ("Baker: %s pace"):format(
      night_now() and "night" or "day"
    ) or "Baker: off",
  }
end

---The studio's item for the HUD, from the ledger alone: what is left of today's paid budget and
---how much of the week played from the cache. Nil when the studio is off or has no key.
---@return table|nil item { icon, name, slot, count?, desc, use, check }
function M.hub_item()
  if not enabled() or not store.key() then
    return nil
  end
  local ledger = store.ledger()
  local rate = budget.hit_rate(budget.week_stats(ledger, this_week()))
  return {
    icon = "󰍬",
    name = "Voice studio",
    slot = "Studio",
    count = rate and (rate .. "%") or nil,
    desc = budget.hub_desc(budget.left_today(ledger, limits()), rate),
    use = function()
      vim.cmd("Voice stats")
    end,
    check = M.stats,
  }
end

---Reads the balance now and starts the baker.
local startup
function M.stop()
  if startup then
    startup:stop()
    startup:close()
    startup = nil
  end
  if timer then
    timer:stop()
    timer:close()
    timer = nil
  end
end

function M.refresh()
  if not enabled() then
    return M.stop()
  end
  if timer or startup then
    return
  end
  startup = vim.defer_fn(function()
    startup = nil
    if not enabled() then
      return
    end
    require("yggdrasil.voice.studio.prune").daily()
    if live() then
      refresh_balance(false)
    end
    M.start()
  end, 15000)
end

function M.setup()
  require("yggdrasil.voice.studio.command").setup()
  M.refresh()
end

return M
